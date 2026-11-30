import json
import logging
import time
from typing import Any, Dict

from shared import redis_client
from shared.database import supabase

logger = logging.getLogger(__name__)

DEFAULT_PLATFORM_CONFIG: Dict[str, Any] = {
    "surge_fee": 50.0,
    "surge_multiplier": 1.0,
    "dispatch_radius_km": 5.0,
    "expanded_radius_km": 10.0,
    "sms_mode": "sandbox",
    "websockets_sync": True,
    "system_load": "optimal",
    "maintenance_mode": False,
    "min_base_fare": 150.0,
    "cancellation_fee": 50.0,
    "auto_assign": True,
    "otp_bypass": False,
}

_LOCAL_CONFIG_CACHE: Dict[str, Any] = {"data": None, "timestamp": 0.0, "ttl": 30.0}


def _normalize_config_row(row: Dict[str, Any]) -> Dict[str, Any]:
    return {
        "surge_fee": float(row.get("surge_fee") if row.get("surge_fee") is not None else 50.0),
        "surge_multiplier": float(row.get("surge_multiplier") if row.get("surge_multiplier") is not None else 1.0),
        "dispatch_radius_km": float(row.get("dispatch_radius_km") if row.get("dispatch_radius_km") is not None else 5.0),
        "expanded_radius_km": float(row.get("expanded_radius_km") if row.get("expanded_radius_km") is not None else 10.0),
        "sms_mode": row.get("sms_mode") or "sandbox",
        "websockets_sync": bool(row.get("websockets_sync", True)),
        "system_load": row.get("system_load") or "optimal",
        "maintenance_mode": bool(row.get("maintenance_mode", False)),
        "min_base_fare": float(row.get("min_base_fare") if row.get("min_base_fare") is not None else 150.0),
        "cancellation_fee": float(row.get("cancellation_fee") if row.get("cancellation_fee") is not None else 50.0),
        "auto_assign": bool(row.get("auto_assign", True)),
        "otp_bypass": bool(row.get("otp_bypass", False)),
        "updated_at": row.get("updated_at"),
    }


def get_live_platform_config() -> Dict[str, Any]:
    """Read Admin-managed platform rules from Redis -> memory -> Supabase -> defaults."""
    try:
        cached = redis_client.get_state("cache:platform:config")
        if cached:
            return json.loads(cached)
    except Exception:
        pass

    now = time.time()
    if _LOCAL_CONFIG_CACHE["data"] is not None and (now - _LOCAL_CONFIG_CACHE["timestamp"]) < _LOCAL_CONFIG_CACHE["ttl"]:
        return _LOCAL_CONFIG_CACHE["data"]

    try:
        result = supabase.table("platform_config").select("*").eq("id", 1).maybe_single().execute()
        if result and result.data:
            config_data = _normalize_config_row(result.data)
            _LOCAL_CONFIG_CACHE["data"] = config_data
            _LOCAL_CONFIG_CACHE["timestamp"] = now
            try:
                redis_client.set_state("cache:platform:config", json.dumps(config_data), ex=60)
            except Exception:
                pass
            return config_data
    except Exception as e:
        logger.warning(f"Could not read platform_config table (using defaults): {e}")

    return _LOCAL_CONFIG_CACHE["data"] or dict(DEFAULT_PLATFORM_CONFIG)


def invalidate_platform_config_cache() -> None:
    """Clear both local and Redis caches when Admin updates platform rules."""
    _LOCAL_CONFIG_CACHE["data"] = None
    _LOCAL_CONFIG_CACHE["timestamp"] = 0.0
    try:
        redis_client.delete_state("cache:platform:config")
    except Exception:
        pass
