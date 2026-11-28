import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../services/simulation_service.dart';
import '../theme/dental_theme.dart';

/// Interactive 3D Dental Model Viewport powered by Three.js inside Flutter WebView.
/// Loads the Sketchfab Mandibular First Molar (Tooth 36) GLB asset offline via
/// the Flutter-to-JavaScript bridge with preserved textures, PBR enamel/dentin
/// rendering, orbit/zoom controls, and localized 3D cavity preparation.
class DentalModel3D extends StatefulWidget {
  final SimulationService service;
  final double height;

  const DentalModel3D({
    super.key,
    required this.service,
    this.height = 310,
  });

  @override
  State<DentalModel3D> createState() => _DentalModel3DState();
}

class _DentalModel3DState extends State<DentalModel3D> {
  static const String _primaryModelAsset = 'assets/models/mandibular_first_molar.glb';
  static const int _glbChunkSize = 256 * 1024;

  late final WebViewController _controller;
  bool _isLoading = true;
  bool _glbInjecting = false;
  bool _glbInjected = false;
  String? _errorMessage;
  String? _errorDetails;

  @override
  void initState() {
    super.initState();
    _initWebViewController();
  }

  void _initWebViewController() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(darkLab)
      ..setOnConsoleMessage((JavaScriptConsoleMessage consoleMessage) {
        debugPrint('[3D Engine Console] [${consoleMessage.level.name}] ${consoleMessage.message}');
      })
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (String url) {
            debugPrint('[3D Viewport] Page started loading: $url');
            if (mounted) {
              setState(() {
                _isLoading = true;
                _glbInjecting = false;
                _glbInjected = false;
                _errorMessage = null;
                _errorDetails = null;
              });
            }
          },
          onPageFinished: (String url) {
            debugPrint('[3D Viewport] Page finished loading: $url');
            if (!mounted) return;
            widget.service.attachWebViewController(_controller);
            _syncCurrentStateTo3D();
            _injectGlbAsset();
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint(
              '[3D WebResourceError] code=${error.errorCode}, desc=${error.description}, '
              'url=${error.url}, isMainFrame=${error.isForMainFrame}',
            );
            // Only fail the view if the main document itself failed to load.
            if (error.isForMainFrame ?? false) {
              if (!mounted) return;
              setState(() {
                _errorMessage = 'Failed to load 3D engine: ${error.description}';
                _errorDetails = 'Resource: ${error.url ?? "assets/3d/index.html"} (Error code: ${error.errorCode})';
                _isLoading = false;
              });
            }
          },
        ),
      )
      ..addJavaScriptChannel(
        'DentSimChannel',
        onMessageReceived: (JavaScriptMessage message) {
          _handleJavaScriptMessage(message.message);
        },
      );

    _load3DContent();
  }

  Future<void> _load3DContent() async {
    try {
      _glbInjecting = false;
      _glbInjected = false;

      if (_controller.platform is AndroidWebViewController) {
        final androidController = _controller.platform as AndroidWebViewController;
        await androidController.setAllowFileAccess(true);
        await androidController.setAllowContentAccess(true);
        if (kDebugMode) {
          await AndroidWebViewController.enableDebugging(true);
        }
      }

      final htmlContent = await rootBundle.loadString('assets/3d/index.html');
      await _controller.loadHtmlString(htmlContent, baseUrl: 'http://localhost/');
      debugPrint('[3D Viewport] In-memory HTML loaded (${htmlContent.length} bytes)');
    } catch (e, stack) {
      debugPrint('[3D Viewport] Error loading HTML string: $e\n$stack');
      try {
        await _controller.loadFlutterAsset('assets/3d/index.html');
      } catch (fallbackError) {
        if (mounted) {
          setState(() {
            _errorMessage = 'Failed to initialize 3D viewport';
            _errorDetails = '$fallbackError';
            _isLoading = false;
          });
        }
      }
    }
  }

  void _handleJavaScriptMessage(String messageJson) {
    try {
      final data = jsonDecode(messageJson) as Map<String, dynamic>;
      final type = data['type'] as String?;

      if (type == 'dom_ready') {
        debugPrint('[3D Viewport] DOM ready signalled');
        widget.service.attachWebViewController(_controller);
        _syncCurrentStateTo3D();
        _injectGlbAsset();
      } else if (type == 'ready') {
        debugPrint('[3D Viewport] Engine signalled ready');
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = null;
            _errorDetails = null;
          });
        }
      } else if (type == 'glb_loaded') {
        final vertices = data['vertices'] ?? 0;
        final hasTexture = data['hasTexture'] ?? false;
        debugPrint('[3D Viewport] Sketchfab Molar GLB mounted ($vertices vertices, hasTexture=$hasTexture)');
        if (mounted && _isLoading) {
          setState(() {
            _isLoading = false;
            _errorMessage = null;
          });
        }
      } else if (type == 'error') {
        final stage = data['stage'] as String? ?? 'general';
        final errorMsg = data['message'] as String? ?? 'Unknown error';
        debugPrint('[3D Viewport] Diagnostic error [$stage]: $errorMsg');
        if (stage == 'webgl_initialization' ||
            stage == 'webgl_renderer' ||
            stage == 'glb_parse_error' ||
            stage == 'glb_decode_exception' ||
            stage == 'glb_missing_mesh') {
          if (mounted) {
            setState(() {
              _errorMessage = '3D Model Loading Issue';
              _errorDetails = '[$stage] $errorMsg';
              _isLoading = false;
            });
          }
        }
      }

      widget.service.onWebMessageReceived(messageJson);
    } catch (e) {
      debugPrint('[3D Viewport] Error decoding message: $e');
    }
  }

  Future<void> _injectGlbAsset() async {
    if (_glbInjecting || _glbInjected) return;
    _glbInjecting = true;
    try {
      final byteData = await rootBundle.load(_primaryModelAsset);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final base64String = base64Encode(bytes);

      await _controller.runJavaScript(
        'if (window.DentSimEngine && window.DentSimEngine.beginGLBTransfer) { window.DentSimEngine.beginGLBTransfer(); }',
      );

      for (int offset = 0; offset < base64String.length; offset += _glbChunkSize) {
        final end = (offset + _glbChunkSize < base64String.length)
            ? offset + _glbChunkSize
            : base64String.length;
        final chunk = base64String.substring(offset, end);
        await _controller.runJavaScript(
          'if (window.DentSimEngine && window.DentSimEngine.appendGLBChunk) { window.DentSimEngine.appendGLBChunk("$chunk"); }',
        );
      }

      await _controller.runJavaScript(
        'if (window.DentSimEngine && window.DentSimEngine.finalizeGLBLoad) { window.DentSimEngine.finalizeGLBLoad(); }',
      );

      _glbInjected = true;
      debugPrint('[3D Viewport] Streamed $_primaryModelAsset (${byteData.lengthInBytes} bytes) to 3D engine');
    } catch (e, stack) {
      debugPrint('[3D Viewport] Failed to load $_primaryModelAsset: $e\n$stack');
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load 3D tooth asset';
          _errorDetails = '$_primaryModelAsset: $e';
          _isLoading = false;
        });
      }
    } finally {
      _glbInjecting = false;
    }
  }

  void _syncCurrentStateTo3D() {
    final s = widget.service;
    _controller.runJavaScript('''
      if (window.DentSimEngine) {
        window.DentSimEngine.setPressure(${s.pressure});
        window.DentSimEngine.setDepth(${s.depth});
        window.DentSimEngine.setSpeed(${s.speed});
        window.DentSimEngine.setInstrument("${s.instrument}");
        if (${s.running}) {
          window.DentSimEngine.start();
        } else {
          window.DentSimEngine.pause();
        }
      }
    ''');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: darkLab,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: blue.withValues(alpha: 0.28), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // 3D Three.js WebGL canvas
          WebViewWidget(
            controller: _controller,
            gestureRecognizers: {
              Factory<OneSequenceGestureRecognizer>(
                () => EagerGestureRecognizer(),
              ),
            },
          ),

          // Loading skeleton state
          if (_isLoading)
            Container(
              color: darkLab,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 38,
                      height: 38,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.8,
                        color: cyan,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'LOADING 3D DENTAL OPERATORY',
                      style: TextStyle(
                        color: cyan,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Mounting anatomical Tooth 36 & textures...',
                      style: TextStyle(
                        color: muted.withValues(alpha: 0.8),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Diagnostic error fallback
          if (_errorMessage != null)
            Container(
              color: darkLab,
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: errorRed, size: 36),
                    const SizedBox(height: 10),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_errorDetails != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        _errorDetails!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        backgroundColor: panel2,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () {
                        setState(() {
                          _isLoading = true;
                          _errorMessage = null;
                          _errorDetails = null;
                        });
                        _load3DContent();
                      },
                      icon: const Icon(Icons.refresh, color: cyan, size: 16),
                      label: const Text('Retry 3D Operatory', style: TextStyle(color: cyan, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
              ),
            ),

          // Top Viewport Quick Tools
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Live status chip
                ListenableBuilder(
                  listenable: widget.service,
                  builder: (context, _) {
                    final running = widget.service.running;
                    final isDrilling = widget.service.isDrilling;
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: panel.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: (isDrilling ? cyan : (running ? blue : muted)).withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDrilling ? cyan : (running ? Colors.greenAccent : Colors.amber),
                              boxShadow: [
                                BoxShadow(
                                  color: (isDrilling ? cyan : Colors.greenAccent).withValues(alpha: 0.6),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isDrilling ? 'DRILLING' : (running ? 'SIMULATING' : 'STANDBY'),
                            style: TextStyle(
                              color: isDrilling ? cyan : (running ? Colors.white : muted),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Quick camera view icons
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _QuickIconButton(
                      icon: Icons.camera_alt_outlined,
                      tooltip: 'Occlusal Top View',
                      onTap: () => widget.service.setCameraView('occlusal'),
                    ),
                    const SizedBox(width: 6),
                    _QuickIconButton(
                      icon: Icons.explore_outlined,
                      tooltip: 'Angled Perspective View',
                      onTap: () => widget.service.setCameraView('perspective'),
                    ),
                    const SizedBox(width: 6),
                    ListenableBuilder(
                      listenable: widget.service,
                      builder: (context, _) => _QuickIconButton(
                        icon: widget.service.touchMode == 'drill'
                            ? Icons.touch_app
                            : Icons.rotate_right,
                        tooltip: widget.service.touchMode == 'drill'
                            ? 'Touch Mode: Drill (Tap to switch to Rotate)'
                            : 'Touch Mode: Rotate (Tap to switch to Drill)',
                        active: widget.service.touchMode == 'drill',
                        onTap: widget.service.toggleMode,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  const _QuickIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active ? cyan.withValues(alpha: 0.25) : panel.withValues(alpha: 0.8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: active ? cyan : blue.withValues(alpha: 0.3),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Tooltip(
          message: tooltip,
          child: Padding(
            padding: const EdgeInsets.all(7),
            child: Icon(icon, size: 16, color: active ? cyan : muted),
          ),
        ),
      ),
    );
  }
}
