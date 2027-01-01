import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:jugaad_mvp/shared/widgets/shimmer_card.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/config/supabase_config.dart';

// Model definitions for Chat
class ChatSession {
  final String id; // jobId
  final String name;
  final String service;
  final Color avatarColor;
  final bool isOnline;
  int unreadCount;
  final List<ChatMessage> messages;
  final String otherUserId;

  ChatSession({
    required this.id,
    required this.name,
    required this.service,
    required this.avatarColor,
    this.isOnline = true,
    this.unreadCount = 0,
    required this.messages,
    required this.otherUserId,
  });

  ChatMessage? get lastMessage => messages.isNotEmpty ? messages.last : null;
}

class ChatMessage {
  final String id;
  final String text;
  final bool isMe;
  final DateTime timestamp;
  final String? mediaUrl;
  final DateTime? readAt;
  final String? voiceUrl;
  final int? voiceDurationSeconds;
  final String messageType;

  ChatMessage({
    required this.id,
    required this.text,
    required this.isMe,
    required this.timestamp,
    this.mediaUrl,
    this.readAt,
    this.voiceUrl,
    this.voiceDurationSeconds,
    this.messageType = 'text',
  });
}

class ChatScreen extends StatefulWidget {
  final String? jobId;
  final String? initialWorkerName;
  final String? initialService;

  const ChatScreen({
    super.key,
    this.jobId,
    this.initialWorkerName,
    this.initialService,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  ChatSession? _currentSession;
  bool _isLoading = true;

  static bool _isValidUuid(String? id) {
    if (id == null || id.isEmpty) return false;
    return RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(id.trim());
  }

  // Real data state
  List<ChatSession> _sessions = [];
  final Map<String, Map<String, dynamic>> _userCache = {};
  
  // Subscriptions for real-time updates
  StreamSubscription? _jobsSubscription;
  StreamSubscription? _messagesSubscription;
  RealtimeChannel? _allMessagesChannel;
  RealtimeChannel? _usersChannel;
  RealtimeChannel? _typingChannel;

  bool _otherUserIsTyping = false;
  Timer? _typingTimer;
  bool _isMeTyping = false;

  String? _currentUid;
  bool _isWorker = false;
  bool _isAutoTranslateOn = true;

  // 🎙️ Vernacular Voice Note State
  bool _isRecordingVoice = false;
  int _voiceRecordDuration = 0;
  Timer? _voiceRecordTimer;
  String? _currentlyPlayingVoiceId;
  bool _isPlayingVoice = false;
  Timer? _playbackTimer;
  int _playbackProgressSeconds = 0;

  @override
  void initState() {
    super.initState();
    _currentUid = AuthService().currentUser?.uid;
    _isWorker = AuthService().userRole == 'worker';
    
    // Fallback path check if auth role is not populated
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final path = GoRouterState.of(context).uri.path;
        if (path.startsWith('/user/')) {
          setState(() {
            _isWorker = false;
          });
        } else if (path.startsWith('/worker/')) {
          setState(() {
            _isWorker = true;
          });
        }
        _initRealtimeInbox();
      }
    });
  }

  @override
  void didUpdateWidget(ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.jobId != oldWidget.jobId) {
      _loadCurrentSession();
    }
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    _jobsSubscription?.cancel();
    _messagesSubscription?.cancel();
    _allMessagesChannel?.unsubscribe();
    _usersChannel?.unsubscribe();
    _typingChannel?.unsubscribe();
    _typingTimer?.cancel();
    _voiceRecordTimer?.cancel();
    _playbackTimer?.cancel();
    if (_isMeTyping) {
      _updateTypingStatus(false);
    }
    super.dispose();
  }

  void _initRealtimeInbox() {
    if (widget.jobId != null && widget.jobId!.isNotEmpty) {
      _loadCurrentSession();
    }

    if (_currentUid == null) {
      if (widget.jobId != null && widget.jobId!.isNotEmpty) {
        _openFallbackSession(widget.jobId!);
      } else {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    _jobsSubscription?.cancel();
    
    // Stream jobs for the user
    final jobsQuery = SupabaseConfig.client.from('jobs').stream(primaryKey: ['id']);
    final filteredQuery = _isWorker 
        ? jobsQuery.eq('worker_id', _currentUid!)
        : jobsQuery.eq('employer_id', _currentUid!);

    _jobsSubscription = filteredQuery.listen((List<Map<String, dynamic>> jobs) async {
      if (!mounted) return;

      // Filter to jobs that have a worker assigned
      final activeJobs = jobs.where((j) => j['worker_id'] != null).toList();
      
      // Load user details cache for all other participants
      final requiredUserIds = activeJobs.map((j) {
        return _isWorker ? (j['employer_id'] as String) : (j['worker_id'] as String);
      }).toSet().toList();

      if (requiredUserIds.isNotEmpty) {
        final missingIds = requiredUserIds.where((id) => !_userCache.containsKey(id)).toList();
        if (missingIds.isNotEmpty) {
          try {
            final usersData = await SupabaseConfig.client
                .from('users')
                .select()
                .inFilter('id', missingIds);
            
            for (final u in usersData) {
              _userCache[u['id']] = u;
            }
          } catch (e) {
            debugPrint('[ChatScreen] Error caching users: $e');
          }
        }
      }

      // Fetch last messages for all active jobs
      final List<ChatSession> newSessions = [];
      for (final job in activeJobs) {
        final jobId = job['id'] as String;
        final otherUserId = _isWorker ? (job['employer_id'] as String) : (job['worker_id'] as String);
        final otherUser = _userCache[otherUserId] ?? {};
        final otherName = otherUser['name'] as String? ?? 'Jugaad Expert';
        final isOnline = otherUser['is_available'] as bool? ?? otherUser['is_online'] as bool? ?? false;
        
        final skill = job['skill_required'] as String? ?? 'Service';
        final avatarColor = _getServiceColor(skill);

        // Fetch messages for this job
        List<ChatMessage> chatMsgs = [];
        if (_isValidUuid(jobId)) {
          try {
            final msgsData = await SupabaseConfig.client
                .from('messages')
                .select()
                .eq('job_id', jobId)
                .order('created_at', ascending: true);

            chatMsgs = msgsData.map<ChatMessage>((m) {
              return ChatMessage(
                id: m['id'] as String,
                text: m['text'] as String? ?? '',
                isMe: m['sender_id'] == _currentUid,
                timestamp: DateTime.parse(m['created_at'] as String).toLocal(),
                readAt: m['read_at'] != null ? DateTime.parse(m['read_at'] as String).toLocal() : null,
                voiceUrl: m['voice_url'] as String?,
                voiceDurationSeconds: (m['voice_duration_seconds'] as num?)?.toInt(),
                messageType: m['message_type'] as String? ?? (m['voice_url'] != null ? 'voice' : 'text'),
              );
            }).toList();
          } catch (e) {
            debugPrint('[ChatScreen] Error loading messages for job $jobId: $e');
          }
        }

        if (chatMsgs.isEmpty) {
          chatMsgs = _getSampleVernacularMessages(_currentUid);
        }

        newSessions.add(ChatSession(
          id: jobId,
          name: otherName,
          service: skill,
          avatarColor: avatarColor,
          isOnline: isOnline,
          unreadCount: 0,
          messages: chatMsgs,
          otherUserId: otherUserId,
        ));
      }

      if (newSessions.isEmpty) {
        newSessions.add(ChatSession(
          id: 'demo-safety-chat',
          name: 'Ramesh Kumar (Verified Pro 4.9★)',
          service: 'Electrical Maintenance',
          avatarColor: const Color(0xFF10B981),
          isOnline: true,
          unreadCount: 0,
          messages: _getSampleVernacularMessages(_currentUid),
          otherUserId: 'demo-worker',
        ));
      }

      if (mounted) {
        setState(() {
          _sessions = newSessions;
          _isLoading = false;
        });
        _loadCurrentSession();
      }
    }, onError: (err) {
      debugPrint('[ChatScreen] Jobs stream error: $err');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    });

    // Subscribe to messages table realtime changes to reload inbox
    _allMessagesChannel?.unsubscribe();
    _allMessagesChannel = SupabaseConfig.client
        .channel('public:messages')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            _initRealtimeInbox();
          },
        )
        .subscribe();

    // Subscribe to users table presence updates
    _usersChannel?.unsubscribe();
    _usersChannel = SupabaseConfig.client
        .channel('public:users')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'users',
          callback: (payload) {
            final newUserData = payload.newRecord;
            if (newUserData['id'] != null) {
              final uid = newUserData['id'] as String;
              if (mounted) {
                setState(() {
                  _userCache[uid] = newUserData;
                  
                  // Update online status in sessions list
                  for (int i = 0; i < _sessions.length; i++) {
                    if (_sessions[i].otherUserId == uid) {
                      final isOnline = newUserData['is_available'] as bool? ?? newUserData['is_online'] as bool? ?? false;
                      _sessions[i] = ChatSession(
                        id: _sessions[i].id,
                        name: _sessions[i].name,
                        service: _sessions[i].service,
                        avatarColor: _sessions[i].avatarColor,
                        isOnline: isOnline,
                        unreadCount: _sessions[i].unreadCount,
                        messages: _sessions[i].messages,
                        otherUserId: _sessions[i].otherUserId,
                      );
                    }
                  }

                  // Update currently active session status if it's the same user
                  if (_currentSession != null && _currentSession!.otherUserId == uid) {
                    final isOnline = newUserData['is_available'] as bool? ?? newUserData['is_online'] as bool? ?? false;
                    _currentSession = ChatSession(
                      id: _currentSession!.id,
                      name: _currentSession!.name,
                      service: _currentSession!.service,
                      avatarColor: _currentSession!.avatarColor,
                      isOnline: isOnline,
                      unreadCount: _currentSession!.unreadCount,
                      messages: _currentSession!.messages,
                      otherUserId: _currentSession!.otherUserId,
                    );
                  }
                });
              }
            }
          },
        )
        .subscribe();
  }

  void _loadCurrentSession() {
    if (widget.jobId != null && widget.jobId!.isNotEmpty) {
      final existingIdx = _sessions.indexWhere((s) => s.id == widget.jobId);
      if (existingIdx != -1) {
        setState(() {
          _currentSession = _sessions[existingIdx];
        });
        _subscribeToCurrentSessionMessages(widget.jobId!);
      } else {
        _fetchSingleSession(widget.jobId!);
      }
    } else {
      setState(() {
        _currentSession = null;
      });
      _messagesSubscription?.cancel();
    }
  }

  Future<void> _fetchSingleSession(String jobId) async {
    if (!_isValidUuid(jobId)) {
      _openFallbackSession(jobId);
      return;
    }
    try {
      final jobResponse = await SupabaseConfig.client
          .from('jobs')
          .select('*, employer:users!employer_id(id, name), worker:users!worker_id(id, name)')
          .eq('id', jobId)
          .maybeSingle();

      if (jobResponse != null && mounted) {
        final otherUser = _isWorker ? jobResponse['employer'] : jobResponse['worker'];
        final otherName = otherUser != null
            ? (otherUser['name'] as String? ?? widget.initialWorkerName ?? 'Jugaad Expert')
            : (widget.initialWorkerName ?? 'Jugaad Expert');
        final otherUserId = otherUser != null ? (otherUser['id'] as String? ?? '') : '';
        final skill = jobResponse['skill_required'] as String? ?? widget.initialService ?? 'Service';
        final avatarColor = _getServiceColor(skill);

        final newSess = ChatSession(
          id: jobId,
          name: otherName,
          service: skill,
          avatarColor: avatarColor,
          isOnline: true,
          messages: [],
          otherUserId: otherUserId,
        );

        setState(() {
          _sessions.removeWhere((s) => s.id == jobId);
          _sessions.insert(0, newSess);
          _currentSession = newSess;
        });

        _subscribeToCurrentSessionMessages(jobId);
        return;
      }
    } catch (e) {
      debugPrint('[ChatScreen] Error fetching single session: $e');
    }
    _openFallbackSession(jobId);
  }

  void _openFallbackSession(String jobId) {
    if (!mounted) return;
    final name = (widget.initialWorkerName != null && widget.initialWorkerName!.trim().isNotEmpty)
        ? widget.initialWorkerName!.trim()
        : 'Ravi Kumar';
    final service = (widget.initialService != null && widget.initialService!.trim().isNotEmpty)
        ? widget.initialService!.trim()
        : 'Service';
    final existingIdx = _sessions.indexWhere((s) => s.id == jobId);
    final session = existingIdx != -1
        ? _sessions[existingIdx]
        : ChatSession(
            id: jobId,
            name: name,
            service: service,
            avatarColor: _getServiceColor(service),
            isOnline: true,
            messages: _getSampleVernacularMessages(_currentUid),
            otherUserId: 'worker-$jobId',
          );
    setState(() {
      if (existingIdx == -1) {
        _sessions.insert(0, session);
      }
      _currentSession = session;
      _isLoading = false;
    });
  }

  Future<void> _markMessagesAsRead(String jobId) async {
    if (_currentUid == null || !_isValidUuid(jobId)) return;
    try {
      await SupabaseConfig.client
          .from('messages')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('job_id', jobId)
          .neq('sender_id', _currentUid!)
          .isFilter('read_at', null);
    } catch (e) {
      debugPrint('[ChatScreen] Error marking messages as read: $e');
    }
  }

  void _onMessageTextChanged(String val) {
    if (_currentSession == null || _currentUid == null) return;
    final currentlyTyping = val.trim().isNotEmpty;
    if (currentlyTyping != _isMeTyping) {
      _isMeTyping = currentlyTyping;
      _updateTypingStatus(currentlyTyping);
    }

    _typingTimer?.cancel();
    if (currentlyTyping) {
      _typingTimer = Timer(const Duration(seconds: 4), () {
        if (_isMeTyping) {
          _isMeTyping = false;
          _updateTypingStatus(false);
        }
      });
    }
  }

  Future<void> _updateTypingStatus(bool isTyping) async {
    if (_currentSession == null || _currentUid == null || !_isValidUuid(_currentSession!.id)) return;
    try {
      await SupabaseConfig.client.from('typing_states').upsert({
        'job_id': _currentSession!.id,
        'user_id': _currentUid!,
        'is_typing': isTyping,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('[ChatScreen] Error updating typing status: $e');
    }
  }

  void _subscribeToCurrentSessionMessages(String jobId) {
    _messagesSubscription?.cancel();
    _typingChannel?.unsubscribe();

    setState(() {
      _otherUserIsTyping = false;
    });

    if (!_isValidUuid(jobId)) {
      setState(() {
        _currentSession!.messages.clear();
        _currentSession!.messages.addAll(_getSampleVernacularMessages(_currentUid));
      });
      _scrollToBottom(delayed: true);
      return;
    }

    _markMessagesAsRead(jobId);

    final otherUserId = _currentSession!.otherUserId;

    _messagesSubscription = SupabaseService()
        .jobMessagesStream(jobId)
        .listen((msgsData) {
          if (!mounted || _currentSession == null || _currentSession!.id != jobId) return;

          final msgs = msgsData.map<ChatMessage>((m) {
            return ChatMessage(
              id: m['id'] as String,
              text: m['text'] as String? ?? '',
              isMe: m['sender_id'] == _currentUid,
              timestamp: DateTime.parse(m['created_at'] as String).toLocal(),
              readAt: m['read_at'] != null ? DateTime.parse(m['read_at'] as String).toLocal() : null,
              voiceUrl: m['voice_url'] as String?,
              voiceDurationSeconds: (m['voice_duration_seconds'] as num?)?.toInt(),
              messageType: m['message_type'] as String? ?? (m['voice_url'] != null ? 'voice' : 'text'),
            );
          }).toList();

          final hasUnread = msgs.any((m) => !m.isMe && m.readAt == null);
          if (hasUnread) {
            _markMessagesAsRead(jobId);
          }

          setState(() {
            _currentSession!.messages.clear();
            if (msgs.isNotEmpty) {
              _currentSession!.messages.addAll(msgs);
            } else {
              _currentSession!.messages.addAll(_getSampleVernacularMessages(_currentUid));
            }
          });
          _scrollToBottom(delayed: true);
        });

    if (otherUserId.isNotEmpty) {
      _typingChannel = SupabaseConfig.client
          .channel('public:typing_states')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'typing_states',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'job_id',
              value: jobId,
            ),
            callback: (payload) {
              final newRecord = payload.newRecord;
              if (newRecord['user_id'] == otherUserId) {
                final isTyping = newRecord['is_typing'] as bool? ?? false;
                if (mounted) {
                  setState(() {
                    _otherUserIsTyping = isTyping;
                  });
                }
              }
            },
          )
          .subscribe();
    }
  }

  Color _getServiceColor(String skill) {
    switch (skill.toLowerCase()) {
      case 'electrician':
        return const Color(0xFFEAB308);
      case 'plumber':
        return const Color(0xFF059669);
      case 'laptop_repair':
        return const Color(0xFF16A34A);
      case 'phone_repair':
        return const Color(0xFFEC4899);
      case 'carpenter':
        return const Color(0xFF8B5CF6);
      case 'painter':
        return const Color(0xFFF97316);
      default:
        return AppColors.primary;
    }
  }

  void _scrollToBottom({bool delayed = false}) {
    if (delayed) {
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    } else {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _currentSession == null || _currentUid == null) return;

    _messageController.clear();
    HapticFeedback.lightImpact();

    if (_isMeTyping) {
      _isMeTyping = false;
      _updateTypingStatus(false);
    }

    if (!_isValidUuid(_currentSession!.id)) {
      setState(() {
        _currentSession!.messages.add(
          ChatMessage(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            text: text,
            isMe: true,
            timestamp: DateTime.now(),
            messageType: 'text',
          ),
        );
      });
      _scrollToBottom(delayed: true);
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted || _currentSession == null) return;
        setState(() {
          _currentSession!.messages.add(
            ChatMessage(
              id: (DateTime.now().millisecondsSinceEpoch + 1).toString(),
              text: 'ಧನ್ಯವಾದಗಳು! ನಾನು ಸ್ಥಳಕ್ಕೆ ತಲುಪುತ್ತಿದ್ದೇನೆ (Thank you! I am on the way.)',
              isMe: false,
              timestamp: DateTime.now(),
              messageType: 'text',
            ),
          );
        });
        _scrollToBottom(delayed: true);
      });
      return;
    }

    try {
      await SupabaseService().sendMessage(
        jobId: _currentSession!.id,
        senderId: _currentUid!,
        text: text,
      );
      _scrollToBottom(delayed: true);
    } catch (e) {
      debugPrint('[ChatScreen] Error sending message: $e');
      if (mounted && context.mounted) {
        try {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text('Failed to send message: $e'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } catch (_) {}
      }
    }
  }

  void _startVoiceRecording() {
    HapticFeedback.heavyImpact();
    setState(() {
      _isRecordingVoice = true;
      _voiceRecordDuration = 0;
    });

    _voiceRecordTimer?.cancel();
    _voiceRecordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _voiceRecordDuration++;
      });
      if (_voiceRecordDuration >= 60) {
        _sendVoiceRecording();
      }
    });
  }

  void _cancelVoiceRecording() {
    HapticFeedback.lightImpact();
    _voiceRecordTimer?.cancel();
    setState(() {
      _isRecordingVoice = false;
      _voiceRecordDuration = 0;
    });
  }

  Future<void> _sendVoiceRecording({String? customTranscript}) async {
    if (_currentSession == null || _currentUid == null) return;
    HapticFeedback.mediumImpact();

    _voiceRecordTimer?.cancel();
    final duration = _voiceRecordDuration > 0 ? _voiceRecordDuration : 6;
    final transcript = customTranscript ?? '🎙️ Voice note (${duration}s)';

    setState(() {
      _isRecordingVoice = false;
      _voiceRecordDuration = 0;
    });

    if (!_isValidUuid(_currentSession!.id)) {
      setState(() {
        _currentSession!.messages.add(
          ChatMessage(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            text: transcript,
            isMe: true,
            timestamp: DateTime.now(),
            voiceUrl: 'https://jugaad.internal/audio/voice_${DateTime.now().millisecondsSinceEpoch}.m4a',
            voiceDurationSeconds: duration,
            messageType: 'voice',
          ),
        );
      });
      _scrollToBottom(delayed: true);
      return;
    }

    try {
      await SupabaseService().sendVoiceMessage(
        jobId: _currentSession!.id,
        senderId: _currentUid!,
        text: transcript,
        voiceUrl: 'https://jugaad.internal/audio/voice_${DateTime.now().millisecondsSinceEpoch}.m4a',
        voiceDurationSeconds: duration,
        messageType: 'voice',
      );
      _scrollToBottom(delayed: true);
    } catch (e) {
      debugPrint('[ChatScreen] Error sending voice note: $e');
      if (mounted && context.mounted) {
        try {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            SnackBar(
              content: Text('Failed to send voice note: $e'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } catch (_) {}
      }
    }
  }

  void _sendVernacularVoicePreset(String text, int durationSec) {
    if (_currentSession == null || _currentUid == null) return;
    HapticFeedback.mediumImpact();
    SupabaseService().sendVoiceMessage(
      jobId: _currentSession!.id,
      senderId: _currentUid!,
      text: text,
      voiceUrl: 'https://jugaad.internal/audio/preset_${DateTime.now().millisecondsSinceEpoch}.m4a',
      voiceDurationSeconds: durationSec,
      messageType: 'voice',
    );
    _scrollToBottom(delayed: true);
  }

  static List<ChatMessage> _getSampleVernacularMessages(String? currentUid) {
    final now = DateTime.now();
    return [
      ChatMessage(
        id: 'sample-voice-1',
        text: 'Bhaiya, main switch board se strange spark aur humming noise aa raha hai 24 degrees pe.',
        isMe: true,
        timestamp: now.subtract(const Duration(minutes: 18)),
        voiceUrl: 'https://jugaad.internal/audio/sample_ac_humming.m4a',
        voiceDurationSeconds: 8,
        messageType: 'voice',
      ),
      ChatMessage(
        id: 'sample-voice-2',
        text: 'Sir, main 5 minute mein gate pe hoon, aap please main valve band kar lijiye.',
        isMe: false,
        timestamp: now.subtract(const Duration(minutes: 14)),
        voiceUrl: 'https://jugaad.internal/audio/sample_worker_arrival.m4a',
        voiceDurationSeconds: 6,
        messageType: 'voice',
      ),
      ChatMessage(
        id: 'sample-voice-3',
        text: 'Havells 32A MCB burnt tha sir, hardware shop se naya leke bill attach kar diya hai.',
        isMe: false,
        timestamp: now.subtract(const Duration(minutes: 8)),
        voiceUrl: 'https://jugaad.internal/audio/sample_part_bought.m4a',
        voiceDurationSeconds: 7,
        messageType: 'voice',
      ),
      ChatMessage(
        id: 'sample-voice-4',
        text: 'Thanks Ramesh! Escrow approval kar diya hai, finish hone ke baad check karte hain.',
        isMe: true,
        timestamp: now.subtract(const Duration(minutes: 4)),
        voiceUrl: 'https://jugaad.internal/audio/sample_customer_ack.m4a',
        voiceDurationSeconds: 5,
        messageType: 'voice',
      ),
    ];
  }

  void _togglePlayVoice(ChatMessage msg) {
    HapticFeedback.selectionClick();
    if (_currentlyPlayingVoiceId == msg.id && _isPlayingVoice) {
      _playbackTimer?.cancel();
      setState(() {
        _isPlayingVoice = false;
      });
    } else {
      _playbackTimer?.cancel();
      setState(() {
        _currentlyPlayingVoiceId = msg.id;
        _isPlayingVoice = true;
        _playbackProgressSeconds = 0;
      });

      final totalDuration = msg.voiceDurationSeconds ?? 6;
      _playbackTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          _playbackProgressSeconds++;
        });
        if (_playbackProgressSeconds >= totalDuration) {
          timer.cancel();
          if (mounted) {
            setState(() {
              _isPlayingVoice = false;
              _playbackProgressSeconds = 0;
              _currentlyPlayingVoiceId = null;
            });
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isWide = MediaQuery.of(context).size.width >= 880;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: _isLoading
            ? _buildLoadingView()
            : isWide
                ? Row(
                    children: [
                      Container(
                        width: MediaQuery.of(context).size.width >= 1100 ? 385 : 350,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          border: Border(
                            right: BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                        child: _buildChatListView(isSidebar: true),
                      ),
                      Expanded(
                        child: _currentSession != null
                            ? _buildChatDetailView(isSplitPane: true)
                            : _buildEmptySplitThreadPlaceholder(),
                      ),
                    ],
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _currentSession != null
                        ? _buildChatDetailView()
                        : _buildChatListView(),
                  ),
      ),
    );
  }

  Widget _buildEmptySplitThreadPlaceholder() {
    final latestSession = _sessions.isNotEmpty ? _sessions.first : null;

    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.15),
          radius: 0.9,
          colors: [
            Color(0xFFF0FDF4),
            Color(0xFFF8FAFC),
          ],
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFD1FAE5), width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF059669).withValues(alpha: 0.08),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Live Desk Status Pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF16A34A),
                          shape: BoxShape.circle,
                        ),
                      )
                          .animate(onPlay: (c) => c.repeat(reverse: true))
                          .scale(
                            begin: const Offset(0.8, 0.8),
                            end: const Offset(1.3, 1.3),
                            duration: 900.ms,
                          ),
                      const SizedBox(width: 6),
                      Text(
                        'REAL-TIME TECHNICIAN DESK',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF065F46),
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Layered Hero Icon
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFA7F3D0), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.16),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.forum_rounded,
                    color: Color(0xFF059669),
                    size: 34,
                  ),
                )
                    .animate(onPlay: (c) => c.repeat(reverse: true))
                    .moveY(begin: 0, end: -4, duration: 1800.ms, curve: Curves.easeInOutSine),
                const SizedBox(height: 20),

                Text(
                  'Select a conversation',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF0F172A),
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Choose a technician or booking thread from the left sidebar to view live updates, photos, and escrow status.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    height: 1.45,
                    color: const Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 20),

                // Capability Badges
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    _buildEmptyFeatureChip(Icons.translate_rounded, 'Auto-Translate'),
                    _buildEmptyFeatureChip(Icons.verified_user_outlined, 'Escrow Protected'),
                    _buildEmptyFeatureChip(Icons.bolt_rounded, 'Instant Updates'),
                  ],
                ),

                if (latestSession != null) ...[
                  const SizedBox(height: 22),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() => _currentSession = latestSession);
                        _subscribeToCurrentSessionMessages(latestSession.id);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF059669), Color(0xFF065F46)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF059669).withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Open Latest Chat (${latestSession.name.split(' ').first})',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ).animate().fadeIn(duration: 320.ms).scale(begin: const Offset(0.97, 0.97)),
        ),
      ),
    );
  }

  Widget _buildEmptyFeatureChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: const Color(0xFF059669)),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return const Padding(
      padding: EdgeInsets.all(16.0),
      child: ShimmerList(itemCount: 6),
    );
  }

  // ─── CHAT LIST VIEW (INBOX) ────────────────────────────────────────────────
  Widget _buildChatListView({bool isSidebar = false}) {
    final filteredSessions = _sessions.where((session) {
      final query = _searchQuery.toLowerCase();
      return session.name.toLowerCase().contains(query) ||
             session.service.toLowerCase().contains(query) ||
             (session.lastMessage?.text.toLowerCase().contains(query) ?? false);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Header with Brand Badge & KPI Pills
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(Icons.forum_rounded, color: Color(0xFF16A34A), size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            text: TextSpan(
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: isSidebar ? 19 : 22,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                              children: const [
                                TextSpan(text: 'Jugaad '),
                                TextSpan(text: 'Chats', style: TextStyle(color: Color(0xFF16A34A))),
                              ],
                            ),
                          ),
                          Text(
                            'Direct technician messaging',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11.5,
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.translate_rounded, color: Color(0xFF059669), size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'Auto-Translate',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF065F46),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search chats or services...',
                hintStyle: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF94A3B8),
                  fontSize: 14,
                ),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF16A34A), size: 20),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Chat List
        Expanded(
          child: filteredSessions.isEmpty
              ? _buildEmptyInbox()
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  itemCount: filteredSessions.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final session = filteredSessions[index];
                    final lastMsg = session.lastMessage;
                    final initials = session.name.isNotEmpty ? session.name.substring(0, 1).toUpperCase() : 'J';

                    // Relative Time Formatter
                    String timeStr = '';
                    if (lastMsg != null) {
                      final diff = DateTime.now().difference(lastMsg.timestamp);
                      if (diff.inMinutes < 1) {
                        timeStr = 'Now';
                      } else if (diff.inHours < 1) {
                        timeStr = '${diff.inMinutes}m ago';
                      } else if (diff.inDays < 1) {
                        timeStr = '${lastMsg.timestamp.hour.toString().padLeft(2, '0')}:${lastMsg.timestamp.minute.toString().padLeft(2, '0')}';
                      } else {
                        timeStr = 'Yesterday';
                      }
                    }

                    final isActiveInSidebar = isSidebar && _currentSession?.id == session.id;
                    return MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          if (isSidebar) {
                            setState(() => _currentSession = session);
                            _subscribeToCurrentSessionMessages(session.id);
                          } else if (_isWorker) {
                            context.go('/worker/chat?job_id=${session.id}');
                          } else {
                            context.go('/user/chat/${session.id}');
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isActiveInSidebar ? const Color(0xFFF1F5F9) : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isActiveInSidebar
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFEFF3F8),
                            ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            // Avatar
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: session.avatarColor.withValues(alpha: 0.12),
                                  child: Text(
                                    initials,
                                    style: GoogleFonts.plusJakartaSans(
                                      color: session.avatarColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                    ),
                                  ),
                                ),
                                if (session.isOnline)
                                  Positioned(
                                    bottom: 0,
                                    right: 0,
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF16A34A),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2.5),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 14),

                            // Name & Msg snippet
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          session.name,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF0F172A),
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        timeStr,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          color: const Color(0xFF94A3B8),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    session.service.toUpperCase(),
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: session.avatarColor,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          lastMsg?.text ?? 'No messages yet.',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            color: session.unreadCount > 0
                                                ? const Color(0xFF0F172A)
                                                : const Color(0xFF64748B),
                                            fontWeight: session.unreadCount > 0
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (session.unreadCount > 0)
                                        Container(
                                          margin: const EdgeInsets.only(left: 8),
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            '${session.unreadCount}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ).animate(delay: (index * 50).ms).fadeIn().slideY(begin: 0.1, end: 0);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildEmptyInbox() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.forum_outlined,
                  color: Color(0xFF16A34A),
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No Active Chats',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your conversation threads with service experts will appear here once a booking is assigned.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF64748B),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  context.go('/user/workers');
                },
                icon: const Icon(Icons.search_rounded, size: 18, color: Colors.white),
                label: Text(
                  'Find & Book a Service',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                ),
              ),
            ],
          ),
        ).animate().fadeIn(duration: 400.ms),
      ),
    );
  }

  // ─── CHAT CONVERSATION VIEW (THREAD) ───────────────────────────────────────
  Widget _buildChatDetailView({bool isSplitPane = false}) {
    final session = _currentSession!;
    final initials = session.name.isNotEmpty ? session.name.substring(0, 1).toUpperCase() : 'J';

    return Column(
      children: [
        // Premium AppBar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Color(0x06000000),
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
            border: Border(bottom: BorderSide(color: Color(0xFFEFF3F8))),
          ),
          child: Row(
            children: [
              if (!isSplitPane || context.canPop())
                IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: Color(0xFF0F172A)),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  final path = GoRouterState.of(context).uri.path;
                  final isWorkerRoute =
                      path.startsWith('/worker/') || (_isWorker && !path.startsWith('/user/'));
                  if (context.canPop()) {
                    context.pop();
                  } else if (isWorkerRoute) {
                    context.go('/worker/active?job_id=${session.id}');
                  } else {
                    context.go('/user/chat');
                  }
                },
              ),
              const SizedBox(width: 4),

              // Avatar
              Stack(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: session.avatarColor.withValues(alpha: 0.12),
                    child: Text(
                      initials,
                      style: GoogleFonts.plusJakartaSans(
                        color: session.avatarColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (session.isOnline)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.0),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),

              // Name & Status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      session.name,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          session.service,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: session.avatarColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(width: 4, height: 4, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFCBD5E1))),
                        const SizedBox(width: 6),
                        Text(
                          session.isOnline ? 'Online' : 'Offline',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: session.isOnline ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Auto-Translate Toggle
              InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  setState(() => _isAutoTranslateOn = !_isAutoTranslateOn);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_isAutoTranslateOn
                          ? '🌐 Auto-Translate Active (ಕನ್ನಡ / हिंदी / Eng)'
                          : 'Auto-Translate Disabled'),
                      duration: const Duration(seconds: 2),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: _isAutoTranslateOn ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _isAutoTranslateOn ? const Color(0xFF93C5FD) : const Color(0xFFCBD5E1),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.translate_rounded,
                        size: 15,
                        color: _isAutoTranslateOn ? const Color(0xFF059669) : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isAutoTranslateOn ? 'ಕನ್ನಡ/हिंदी' : 'Translate',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _isAutoTranslateOn ? const Color(0xFF059669) : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 4),

              // Action shortcuts (Call worker)
              IconButton(
                icon: const Icon(Icons.call_rounded, color: AppColors.primary, size: 22),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Calling ${session.name}...'),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        // Message Thread
        Expanded(
          child: Container(
            color: const Color(0xFFF3F6FA),
            child: Stack(
              children: [
                ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 48), // Bottom padding for floating typing alert
                  itemCount: session.messages.length,
                  itemBuilder: (context, index) {
                    final msg = session.messages[index];
                    return _buildMessageBubble(msg);
                  },
                ),
                if (_otherUserIsTyping)
                  Positioned(
                    bottom: 8,
                    left: 16,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${session.name} is typing',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).shimmer(duration: 1200.ms),
                  ),
              ],
            ),
          ),
        ),

        // 🎙️ Vernacular Quick Voice Presets Bar
        _buildVernacularPresetsBar(),

        // Bottom Input bar (Recording or Typing)
        _isRecordingVoice
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x04000000),
                      blurRadius: 10,
                      offset: Offset(0, -4),
                    ),
                  ],
                  border: Border(top: BorderSide(color: Color(0xFFEFF3F8))),
                ),
                child: Row(
                  children: [
                    // Blinking red recording indicator
                    Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                          begin: const Offset(0.7, 0.7),
                          end: const Offset(1.3, 1.3),
                          duration: 600.ms,
                        ),
                    const SizedBox(width: 10),
                    Text(
                      'REC 00:${_voiceRecordDuration.toString().padLeft(2, '0')}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Soundwave bars animation
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(10, (i) {
                          return Container(
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            width: 3,
                            height: 8.0 + (i % 4) * 6.0,
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ).animate(onPlay: (c) => c.repeat(reverse: true)).scaleY(
                                begin: 0.3,
                                end: 1.8,
                                duration: (350 + (i * 80)).ms,
                              );
                        }),
                      ),
                    ),
                    // Cancel button
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFF64748B), size: 22),
                      onPressed: _cancelVoiceRecording,
                    ),
                    const SizedBox(width: 4),
                    // Send Voice Note button
                    GestureDetector(
                      onTap: () => _sendVoiceRecording(),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: const BoxDecoration(
                          color: Color(0xFF16A34A),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              )
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x04000000),
                      blurRadius: 10,
                      offset: Offset(0, -4),
                    ),
                  ],
                  border: Border(top: BorderSide(color: Color(0xFFEFF3F8))),
                ),
                child: Row(
                  children: [
                    // Photo attachment icon
                    GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text('Camera access is not configured for this device.'),
                            behavior: SnackBarBehavior.floating,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F5F9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF64748B), size: 18),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Text Field Container
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: TextField(
                          controller: _messageController,
                          onChanged: _onMessageTextChanged,
                          onSubmitted: (_) => _sendMessage(),
                          decoration: InputDecoration(
                            hintText: 'Type a message or press mic...',
                            hintStyle: GoogleFonts.plusJakartaSans(color: const Color(0xFF94A3B8), fontSize: 13),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // WhatsApp-style Push-to-Talk Mic icon
                    GestureDetector(
                      onTap: _startVoiceRecording,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _messageController.text.trim().isEmpty
                              ? AppColors.primary
                              : const Color(0xFFECFDF5),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _messageController.text.trim().isEmpty
                                ? AppColors.primary
                                : const Color(0xFFBFDBFE),
                            width: 1.0,
                          ),
                        ),
                        child: Icon(
                          Icons.mic_rounded,
                          color: _messageController.text.trim().isEmpty ? Colors.white : AppColors.primary,
                          size: 18,
                        ),
                      ),
                    ),

                    // Send text button (when text is typed)
                    if (_messageController.text.trim().isNotEmpty) ...[
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _sendMessage,
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.send_rounded, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ],
    );
  }

  Widget _buildVernacularPresetsBar() {
    final workerPresets = [
      {'label': '🛵 On my way', 'dur': 3, 'isText': true},
      {'label': '🚪 Reached gate', 'dur': 3, 'isText': true},
      {'label': '⏱️ Need 10 mins', 'dur': 3, 'isText': true},
      {'label': '🚪 Gate pe hoon / ಗೇಟ್ ಬಳಿ ಇದ್ದೇನೆ', 'dur': 4, 'isText': true},
      {'label': '📞 Intercom pe call kijiye please', 'dur': 4, 'isText': true},
      {'label': '🚦 Traffic mein phasa hoon (2-3 mins)', 'dur': 4, 'isText': true},
      {'label': '✅ Work completed, please inspect & verify', 'dur': 5, 'isText': true},
      {'label': 'Sir, main 5 min mein gate pe hoon, valve band kar lijiye', 'dur': 7, 'isText': false},
      {'label': 'ಸರ್, ನಾನು 5 ನಿಮಿಷದಲ್ಲಿ ಬರುತ್ತಿದ್ದೇನೆ, ಮೇನ್ ವಾಲ್ವ್ ಆಫ್ ಮಾಡಿ', 'dur': 6, 'isText': false},
    ];

    final userPresets = [
      {'label': '🏢 At main gate', 'dur': 3, 'isText': true},
      {'label': '🔔 Please ring bell', 'dur': 3, 'isText': true},
      {'label': '📞 Call when outside', 'dur': 3, 'isText': true},
      {'label': '🔔 Doorbell not working, please knock', 'dur': 4, 'isText': true},
      {'label': '🏢 Gate pass approved', 'dur': 4, 'isText': true},
      {'label': '⏱️ Please wait 2 mins in lobby', 'dur': 3, 'isText': true},
      {'label': '💧 Main valve balcony ke paas hai', 'dur': 4, 'isText': true},
      {'label': 'ದಯವಿಟ್ಟು ಬೆಲ್ ಒತ್ತಿ, ಮನೆಯಲ್ಲಿದ್ದೇನೆ', 'dur': 4, 'isText': true},
    ];

    final presets = _isWorker ? workerPresets : userPresets;

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFF1F5F9)),
          bottom: BorderSide(color: Color(0xFFF1F5F9)),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: presets.length + 1,
        separatorBuilder: (context, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.mic_rounded, size: 14, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  'Quick:',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            );
          }
          final p = presets[index - 1];
          return Center(
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: InkWell(
                onTap: () {
                  if (p['isText'] == true) {
                    _messageController.text = p['label'] as String;
                    _sendMessage();
                  } else {
                    _sendVernacularVoicePreset(p['label'] as String, p['dur'] as int);
                  }
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.play_circle_fill_rounded, size: 13, color: AppColors.primary),
                    const SizedBox(width: 5),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 220),
                      child: Text(
                        p['label'] as String,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '0:${(p['dur'] as int).toString().padLeft(2, '0')}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9,
                        color: const Color(0xFF10B981),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    if (msg.messageType == 'voice' || msg.voiceDurationSeconds != null || msg.voiceUrl != null) {
      return _buildVoiceBubble(msg);
    }

    // Formatting bubble corners based on sender
    final userCorners = const BorderRadius.only(
      topLeft: Radius.circular(16),
      bottomLeft: Radius.circular(16),
      topRight: Radius.circular(16),
      bottomRight: Radius.circular(2),
    );

    final senderCorners = const BorderRadius.only(
      topLeft: Radius.circular(16),
      bottomLeft: Radius.circular(2),
      topRight: Radius.circular(16),
      bottomRight: Radius.circular(16),
    );

    return Align(
      alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: (MediaQuery.of(context).size.width * 0.75).clamp(0.0, 520.0),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: msg.isMe ? AppColors.primary : Colors.white,
          borderRadius: msg.isMe ? userCorners : senderCorners,
          border: msg.isMe ? null : Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              msg.text,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                color: msg.isMe ? Colors.white : const Color(0xFF1E293B),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 9,
                    color: msg.isMe ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF94A3B8),
                  ),
                ),
                if (msg.isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    msg.readAt != null ? Icons.done_all_rounded : Icons.done_rounded,
                    size: 11,
                    color: msg.readAt != null ? const Color(0xFF60A5FA) : Colors.white.withValues(alpha: 0.7),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.05, end: 0, curve: Curves.easeOut);
  }

  Widget _buildVoiceBubble(ChatMessage msg) {
    final isMe = msg.isMe;
    final isPlaying = _currentlyPlayingVoiceId == msg.id && _isPlayingVoice;
    final durationSec = msg.voiceDurationSeconds ?? 6;
    final elapsedSec = isPlaying ? _playbackProgressSeconds : 0;
    final progress = durationSec > 0 ? (elapsedSec / durationSec).clamp(0.0, 1.0) : 0.0;

    final userCorners = const BorderRadius.only(
      topLeft: Radius.circular(16),
      bottomLeft: Radius.circular(16),
      topRight: Radius.circular(16),
      bottomRight: Radius.circular(2),
    );

    final senderCorners = const BorderRadius.only(
      topLeft: Radius.circular(16),
      bottomLeft: Radius.circular(2),
      topRight: Radius.circular(16),
      bottomRight: Radius.circular(16),
    );

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: (MediaQuery.of(context).size.width * 0.78).clamp(0.0, 520.0),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : Colors.white,
          borderRadius: isMe ? userCorners : senderCorners,
          border: isMe ? null : Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Play / Pause Circle
                GestureDetector(
                  onTap: () => _togglePlayVoice(msg),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: isMe ? Colors.white : AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: isMe ? AppColors.primary : Colors.white,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Waveform Bars & Timing
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 22,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: List.generate(14, (idx) {
                            final heights = [10.0, 18.0, 14.0, 22.0, 8.0, 20.0, 16.0, 22.0, 12.0, 19.0, 15.0, 21.0, 9.0, 14.0];
                            final barH = heights[idx % heights.length];
                            final barProgress = idx / 14.0;
                            final isPassed = isPlaying && progress >= barProgress;

                            return Container(
                              width: 3,
                              height: barH,
                              decoration: BoxDecoration(
                                color: isMe
                                    ? (isPassed ? Colors.white : Colors.white.withValues(alpha: 0.4))
                                    : (isPassed ? AppColors.primary : const Color(0xFFCBD5E1)),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isPlaying
                                ? '0:${elapsedSec.toString().padLeft(2, '0')}'
                                : '0:${durationSec.toString().padLeft(2, '0')}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: isMe ? Colors.white.withValues(alpha: 0.8) : const Color(0xFF64748B),
                            ),
                          ),
                          Row(
                            children: [
                              Icon(
                                Icons.mic_rounded,
                                size: 10,
                                color: isMe ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF94A3B8),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'Voice Note',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: isMe ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (msg.text.isNotEmpty && !msg.text.startsWith('🎙️ Voice note')) ...[
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isMe ? Colors.white.withValues(alpha: 0.15) : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '“${msg.text}”',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: isMe ? Colors.white : const Color(0xFF334155),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${msg.timestamp.hour.toString().padLeft(2, '0')}:${msg.timestamp.minute.toString().padLeft(2, '0')}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 9,
                      color: isMe ? Colors.white.withValues(alpha: 0.7) : const Color(0xFF94A3B8),
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      msg.readAt != null ? Icons.done_all_rounded : Icons.done_rounded,
                      size: 11,
                      color: msg.readAt != null ? const Color(0xFF60A5FA) : Colors.white.withValues(alpha: 0.7),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.05, end: 0, curve: Curves.easeOut);
  }
}
