import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../services/xtream_auth_service.dart';
import '../services/xtream_client_service.dart';

class VideoPlayerScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final String type; // 'live', 'vod', 'series'

  const VideoPlayerScreen({super.key, required this.item, required this.type});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final Player player;
  late final VideoController controller;
  
  bool _isPlaying = true;
  bool _showControls = true;
  Timer? _hideTimer;
  
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  bool _isReconnecting = false;
  
  List<AudioTrack> _audioTracks = [];
  AudioTrack? _selectedAudioTrack;
  
  // To handle track selector
  bool _showTrackSelector = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    // 1. Motor de Video (Core de Rendimiento) y Carga Adelantada
    player = Player(
      configuration: const PlayerConfiguration(
        bufferSize: 1024 * 1024 * 64, // 64MB buffer caching (~5-10m)
      ),
    );

    // Configurando opciones libmpv nativas para HLS/ABR y Audio Passthrough
    // (Managed via PlayerConfiguration arguments if needed)
    
    controller = VideoController(player);

    player.stream.playing.listen((playing) {
      if (mounted) setState(() => _isPlaying = playing);
    });
    
    player.stream.buffering.listen((buffering) {
      if (mounted) {
        setState(() {
          if (buffering && !_isReconnecting) {
             // Buffer de Emergencia
             _isReconnecting = true;
          } else if (!buffering) {
             _isReconnecting = false;
          }
        });
      }
    });

    player.stream.position.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });

    player.stream.duration.listen((dur) {
      if (mounted) setState(() => _duration = dur);
    });

    player.stream.tracks.listen((tracks) {
      if (mounted) {
        setState(() {
          _audioTracks = tracks.audio;
          _selectedAudioTrack = player.state.track.audio;
        });
      }
    });

    _startHideTimer();
    _playVideo();
  }

  Future<void> _playVideo() async {
    final prefs = await XtreamAuthService.getStoredCredentials();
    if (prefs == null) return;
    
    final id = widget.item['stream_id']?.toString() ?? widget.item['series_id']?.toString() ?? '';
    final url = XtreamClientService.buildStreamUrl(
      serverUrl: prefs['server']!,
      username: prefs['username']!,
      password: prefs['password']!,
      streamId: id,
      type: widget.type,
      extension: widget.item['container_extension']?.toString(),
    );

    await player.open(Media(url));
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isPlaying && !_showTrackSelector) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
      if (_showControls) _startHideTimer();
    });
  }

  void _togglePlay() {
    player.playOrPause();
    _startHideTimer();
  }

  void _seek(Duration offset) {
    var newPosition = _position + offset;
    if (newPosition < Duration.zero) newPosition = Duration.zero;
    if (newPosition > _duration) newPosition = _duration;
    player.seek(newPosition);
    _startHideTimer();
  }
  
  void _selectAudioTrack(AudioTrack track) {
    player.setAudioTrack(track);
    setState(() {
      _selectedAudioTrack = track;
      _showTrackSelector = false;
    });
    _startHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    player.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(d.inMinutes.remainder(60).abs());
    String twoDigitSeconds = twoDigits(d.inSeconds.remainder(60).abs());
    if (d.inHours > 0) {
      return "${twoDigits(d.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
    }
    return "$twoDigitMinutes:$twoDigitSeconds";
  }

  Widget _buildModoDiosControls() {
    return AnimatedOpacity(
      opacity: _showControls ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOutBack,
      child: Container(
        color: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Header with Glassmorphism
            ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + 16, bottom: 16, left: 24, right: 24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: IconButton(
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.white, size: 32),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          widget.item['name'] ?? widget.item['title'] ?? 'Reproduciendo',
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w600, letterSpacing: 0.5),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), shape: BoxShape.circle),
                        child: IconButton(
                          icon: const Icon(Icons.subtitles_rounded, color: Colors.white, size: 28),
                          focusNode: FocusNode(onKeyEvent: (node, event) {
                            if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter)) {
                              setState(() => _showTrackSelector = true);
                              return KeyEventResult.handled;
                            }
                            return KeyEventResult.ignored;
                          }),
                          onPressed: () {
                             setState(() => _showTrackSelector = true);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            
            // Center Play/Pause glass controls
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 56,
                  icon: const Icon(Icons.replay_10_rounded, color: Colors.white70),
                  onPressed: () => _seek(const Duration(seconds: -10)),
                ),
                const SizedBox(width: 48),
                ClipRRect(
                  borderRadius: BorderRadius.circular(60),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: InkWell(
                      onTap: _togglePlay,
                      borderRadius: BorderRadius.circular(60),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1.5),
                        ),
                        child: Icon(
                          _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          size: 48,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 48),
                IconButton(
                  iconSize: 56,
                  icon: const Icon(Icons.forward_10_rounded, color: Colors.white70),
                  onPressed: () => _seek(const Duration(seconds: 10)),
                ),
              ],
            ),
            
            // Bottom Progress Bar with iOS style
            ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  padding: const EdgeInsets.only(top: 24, bottom: 48, left: 32, right: 32),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black.withValues(alpha: 0.8), Colors.transparent],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(_formatDuration(_position), style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: SliderTheme(
                              data: SliderThemeData(
                                thumbColor: Colors.white,
                                activeTrackColor: Colors.white,
                                inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                                trackHeight: 6.0,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8.0, elevation: 5),
                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 16.0),
                                trackShape: const RoundedRectSliderTrackShape(),
                              ),
                              child: Slider(
                                value: _position.inMilliseconds.toDouble(),
                                min: 0.0,
                                max: _duration.inMilliseconds.toDouble() > 0 ? _duration.inMilliseconds.toDouble() : 1.0,
                                onChanged: (val) {
                                  player.seek(Duration(milliseconds: val.toInt()));
                                  _startHideTimer();
                                },
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(_formatDuration(_duration), style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackSelector() {
    return Center(
      child: Container(
        width: 300,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Pista de Audio', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const Divider(color: Colors.white24, height: 1),
            ..._audioTracks.map((track) {
              final isSelected = _selectedAudioTrack?.id == track.id;
              return ListTile(
                title: Text(track.title ?? track.language ?? 'Pista Desconocida', style: const TextStyle(color: Colors.white)),
                subtitle: Text(track.language ?? 'Auto', style: const TextStyle(color: Colors.white54)),
                trailing: isSelected ? const Icon(Icons.check, color: Colors.white) : null,
                autofocus: isSelected, // D-Pad focus
                onTap: () => _selectAudioTrack(track),
              );
            }),
            const Divider(color: Colors.white24, height: 1),
            ListTile(
              title: const Center(child: Text('Cerrar', style: TextStyle(color: Colors.redAccent))),
              onTap: () => setState(() => _showTrackSelector = false),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        autofocus: true,
        onKeyEvent: (node, event) {
          if (event is KeyDownEvent) {
             _startHideTimer();
             if (!_showControls) {
               setState(() => _showControls = true);
             }
             if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                _seek(const Duration(seconds: -10));
                return KeyEventResult.handled;
             }
             if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                _seek(const Duration(seconds: 10));
                return KeyEventResult.handled;
             }
             if (event.logicalKey == LogicalKeyboardKey.select || event.logicalKey == LogicalKeyboardKey.enter) {
                if (_showControls && !_showTrackSelector) {
                   _togglePlay();
                } else {
                   setState(() => _showControls = true);
                }
                return KeyEventResult.handled;
             }
          }
          return KeyEventResult.ignored;
        },
        child: GestureDetector(
          onTap: _toggleControls,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Reproductor de Video
              Video(
                controller: controller,
                controls: (state) => const SizedBox.shrink(), // Usamos controles personalizados
              ),
              
              // Controles Personalizados
              if (!_showTrackSelector) _buildModoDiosControls(),
              
              // Menú de Audios
              if (_showTrackSelector)
                 GestureDetector(
                   onTap: () => setState(() => _showTrackSelector = false),
                   child: Container(
                     color: Colors.black54,
                     child: BackdropFilter(
                       filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                       child: _buildTrackSelector(),
                     ),
                   ),
                 ),

              // Reconnecting / Buffering Overlay (Buffer de Emergencia)
              if (_isReconnecting)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        CircularProgressIndicator(color: Colors.white),
                        SizedBox(height: 16),
                        Text('Reconectando...', style: TextStyle(color: Colors.white, fontSize: 16)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
