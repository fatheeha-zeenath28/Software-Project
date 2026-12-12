import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

import '../../services/video_api.dart';

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.videoApi,
    required this.videoId,
    required this.title,
  });

  final VideoApi videoApi;
  final int videoId;
  final String title;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;

  Timer? _heartbeatTimer;

  bool _loading = true;
  String? _error;

  int? _sessionId;
  bool _startingSession = false;
  bool _wasPlaying = false;
  bool _closing = false;
  bool _ended = false;
  bool _heartbeatInFlight = false;

  double _completionPercent = 0;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      final results = await Future.wait([
        widget.videoApi.streamUrl(widget.videoId),
        widget.videoApi.myProgress(widget.videoId),
      ]);

      final streamUrl = results[0] as String;
      final previousProgress = results[1] as Map<String, dynamic>?;

      final lastPosition =
          (previousProgress?['lastPositionSeconds'] as num?)?.toInt() ?? 0;

      _completionPercent =
          (previousProgress?['completionPercent'] as num?)?.toDouble() ?? 0;

      final controller = VideoPlayerController.networkUrl(Uri.parse(streamUrl));

      _videoController = controller;

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      if (lastPosition > 0) {
        final durationSeconds = controller.value.duration.inSeconds;

        final safePosition = lastPosition < durationSeconds ? lastPosition : 0;

        if (safePosition > 0) {
          await controller.seekTo(Duration(seconds: safePosition));
        }
      }

      if (!mounted) return;

      _chewieController = ChewieController(
        videoPlayerController: controller,
        autoPlay: false,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
      );

      controller.addListener(_videoListener);

      setState(() {
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  int get _currentPosition {
    return _videoController?.value.position.inSeconds ?? 0;
  }

  void _videoListener() {
    final controller = _videoController;

    if (controller == null || !controller.value.isInitialized) {
      return;
    }

    final value = controller.value;

    if (value.isPlaying) {
      if (!_wasPlaying) {
        _wasPlaying = true;
        _startSession();
      }
    } else if (_wasPlaying) {
      _wasPlaying = false;

      _heartbeatTimer?.cancel();

      final finished =
          value.duration > Duration.zero && value.position >= value.duration;

      if (finished) {
        _endSession();
      } else {
        _sendPause();
      }
    }
  }

  Future<void> _startSession() async {
    if (_sessionId != null || _startingSession || _closing || _ended) {
      return;
    }

    _startingSession = true;

    try {
      final response = await widget.videoApi.progress(
        widget.videoId,
        event: 'START',
        positionSeconds: _currentPosition,
      );

      _sessionId = (response['sessionId'] as num?)?.toInt();

      if (_sessionId == null) {
        throw Exception('Server did not return a session ID.');
      }

      if (_closing || _ended) {
        await _sendEnd();
      } else if (_videoController?.value.isPlaying == true) {
        _startHeartbeat();
      } else {
        // Playback may have been paused while START was pending.
        await _sendPause();
      }
    } catch (e) {
      debugPrint('Unable to start video session: $e');
    } finally {
      _startingSession = false;
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();

    if (_closing || _ended || _sessionId == null) return;

    _heartbeatTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      final controller = _videoController;

      if (controller == null ||
          !controller.value.isInitialized ||
          !controller.value.isPlaying ||
          _closing ||
          _ended ||
          _heartbeatInFlight) {
        return;
      }

      _sendEvent('HEARTBEAT');
    });
  }

  Future<void> _sendPause() async {
    _heartbeatTimer?.cancel();

    if (_sessionId == null || _closing || _ended) return;

    await _sendEvent('PAUSE');
  }

  Future<void> _sendEvent(String event) async {
    final sessionId = _sessionId;

    if (sessionId == null || _closing || _ended) return;

    if (event == 'HEARTBEAT') {
      if (_heartbeatInFlight) return;
      _heartbeatInFlight = true;
    }

    try {
      final response = await widget.videoApi.progress(
        widget.videoId,
        event: event,
        positionSeconds: _currentPosition,
        sessionId: sessionId,
      );

      if (!mounted) return;

      final serverProgress = response['completionPercent'];

      if (serverProgress is num) {
        setState(() {
          _completionPercent = serverProgress.toDouble();
        });
      }
    } catch (e) {
      debugPrint('Unable to send $event event: $e');
    } finally {
      if (event == 'HEARTBEAT') {
        _heartbeatInFlight = false;
      }
    }
  }

  Future<void> _endSession() async {
    if (_closing || _ended) return;

    _closing = true;
    _heartbeatTimer?.cancel();

    if (_sessionId != null) {
      await _sendEnd();
    }
    // If START is still pending, _startSession will send END
    // after receiving the session ID.
  }

  Future<void> _sendEnd() async {
    if (_ended || _sessionId == null) return;

    _ended = true;
    _heartbeatTimer?.cancel();

    final sessionId = _sessionId!;
    final finalPosition = _currentPosition;

    try {
      final response = await widget.videoApi.progress(
        widget.videoId,
        event: 'END',
        positionSeconds: finalPosition,
        sessionId: sessionId,
      );

      final serverProgress = response['completionPercent'];

      if (mounted && serverProgress is num) {
        setState(() {
          _completionPercent = serverProgress.toDouble();
        });
      }
    } catch (e) {
      debugPrint('Unable to send END event: $e');
    }
  }

  @override
  void dispose() {
    // Capture and send END before disposing the video controller.
    _endSession();

    _heartbeatTimer?.cancel();

    _videoController?.removeListener(_videoListener);
    _chewieController?.dispose();
    _videoController?.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  'Unable to load video.\n$_error',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _buildPlayer(),
    );
  }

  Widget _buildPlayer() {
    final chewie = _chewieController;

    if (chewie == null) {
      return const Center(child: Text('Video player is unavailable.'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AspectRatio(
          aspectRatio: _videoController!.value.aspectRatio,
          child: Chewie(controller: chewie),
        ),
        const SizedBox(height: 20),
        Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        Text(
          'Learning progress',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: (_completionPercent / 100).clamp(0.0, 1.0),
        ),
        const SizedBox(height: 6),
        Text('${_completionPercent.toStringAsFixed(0)}% completed'),
      ],
    );
  }
}
