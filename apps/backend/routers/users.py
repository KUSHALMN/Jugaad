from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel
from shared.auth import verify_firebase_token
from shared.database import supabase
from datetime import datetime, timezone
import logging

logger = logging.getLogger(__name__)
router = APIRouter()

from typing import Optional

class UpdateUserProfileRequest(BaseModel):
    name: Optional[str] = None
    email: Optional[str] = None
    phone: Optional[str] = None
    avatar_url: Optional[str] = None
    address: Optional[dict] = None

class FCMTokenPayload(BaseModel):
    token: str

USER_PROFILE_FIELDS = "id, firebase_uid, name, email, phone, avatar_url, address, role, created_at, updated_at"

@router.get("/me")
def get_profile(uid: str = Depends(verify_firebase_token)):
    result = supabase.table("users").select(USER_PROFILE_FIELDS).eq("firebase_uid", uid).single().execute()
    if not result.data:
        raise HTTPException(status_code=444, detail="User not found")
    return result.data

@router.put("/me")
def update_profile(body: UpdateUserProfileRequest, uid: str = Depends(verify_firebase_token)):
    # Whitelist updatable fields; ignore/strip any attempt to modify role, id, or firebase_uid
    updates = {k: v for k, v in body.model_dump(exclude_unset=True).items() if v is not None}
    for protected in ("role", "id", "firebase_uid", "created_at"):
        updates.pop(protected, None)

    if not updates:
        return {"status": "success", "message": "No changes to update"}

    updates["updated_at"] = datetime.now(timezone.utc).isoformat()
    supabase.table("users").update(updates).eq("firebase_uid", uid).execute()
    
    # Invalidate Redis user cache so subsequent auth checks get the updated profile immediately
    try:
        from shared import redis_client
        redis_client.delete_state(f"user_cache:{uid}")
    except Exception:
        pass

    return {"status": "success", "message": "Profile updated"}

@router.post("/me/fcm-token")
@router.patch("/me/fcm-token")
def update_my_fcm_token(body: FCMTokenPayload, uid: str = Depends(verify_firebase_token)):
    try:
        supabase.table("users").update({
            "fcm_token": body.token,
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }).eq("firebase_uid", uid).execute()
        return {"status": "success", "message": "FCM token updated"}
    except Exception as e:
        logger.error(f"Failed to update FCM token: {e}")
        raise HTTPException(500, "Failed to update FCM token")

@router.post("/sync")
def sync_user(payload: dict, uid: str = Depends(verify_firebase_token)):
    result = supabase.table("users").select("id").eq("firebase_uid", uid).execute()
    
    if not result.data:
        # New user
        insert_data = {
            "id": uid,
            "firebase_uid": uid,
            "email": payload.get("email") or None,
            "name": payload.get("name", ""),
            "phone": payload.get("phone") or None,
            "role": payload.get("role", "employer"),
        }
        if payload.get("photo_url"):
            insert_data["avatar_url"] = payload["photo_url"]
        supabase.table("users").insert(insert_data).execute()
        logger.info(f"User synced (created): {uid}")
    else:
        # Existing user
        update_data = {}
        if payload.get("email"): update_data["email"] = payload["email"]
        if payload.get("name"): update_data["name"] = payload["name"]
        if payload.get("phone"): update_data["phone"] = payload["phone"]
        if payload.get("photo_url"): update_data["avatar_url"] = payload["photo_url"]
        if update_data:
            supabase.table("users").update(update_data).eq("firebase_uid", uid).execute()
        logger.info(f"User synced (updated): {uid}")
        
    return {"status": "success", "message": "User synced"}

@router.post("/{user_id}/fcm-token")
def user_fcm_token(user_id: str, payload: dict, uid: str = Depends(verify_firebase_token)):
    if uid != user_id:
        raise HTTPException(status_code=403, detail="Not authorized")
    token = payload.get("token")
    if token:
        supabase.table("users").update({
            "fcm_token": token,
            "updated_at": datetime.now(timezone.utc).isoformat(),
        }).eq("firebase_uid", user_id).execute()
    return {"status": "success"}

@router.post("/delete-account")
def delete_account(uid: str = Depends(verify_firebase_token)):
    try:
        now_str = datetime.now(timezone.utc).isoformat()
        anonymized_name = f"Deleted User {uid[:6]}"
        supabase.table("users").update({
            "name": anonymized_name,
            "email": None,
            "phone": None,
            "fcm_token": None,
            "status": "deleted",
            "updated_at": now_str,
        }).eq("firebase_uid", uid).execute()

        try:
            # Check worker by id = uid (standard) or user_id = uid
            worker_update_data = {
                "status": "deleted",
                "is_active": False,
                "is_available": False,
                "phone": None,
                "updated_at": now_str,
            }
            res_id = supabase.table("workers").update(worker_update_data).eq("id", uid).execute()
            if not res_id or not res_id.data:
                supabase.table("workers").update(worker_update_data).eq("user_id", uid).execute()
        except Exception as we:
            logger.warning(f"No worker record to update or table worker error: {we}")

        # Evict any Redis user caches
        try:
            from shared import redis_client
            r = redis_client.get_client()
            if r:
                r.delete(f"user_cache:{uid}")
        except Exception:
            pass

        return {"status": "success", "message": "Account and associated personal data successfully deleted"}
    except Exception as e:
        logger.error(f"Failed to delete account for {uid}: {e}")
        raise HTTPException(500, "Failed to delete account")

