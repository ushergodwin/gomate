import 'package:flutter/material.dart';

class SliderButton extends StatefulWidget {
  final String text;
  final Future<void> Function() onComplete;
  final bool isLoading;
  final bool isActive;

  const SliderButton({
    super.key,
    required this.text,
    required this.onComplete,
    this.isLoading = false,
    this.isActive = false,
  });

  @override
  State<SliderButton> createState() => _SliderButtonState();
}

class _SliderButtonState extends State<SliderButton> {
  double _value = 0.0;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.isActive;
    _value = widget.isActive ? 1.0 : 0.0;
  }

  @override
  void didUpdateWidget(SliderButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive) {
      _isCompleted = widget.isActive;
      _value = widget.isActive ? 1.0 : 0.0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final buttonColor = _isCompleted ? Colors.red : Colors.green;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Text(
                  widget.text,
                  style: TextStyle(
                    color: Colors.grey[800],
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                widget.isLoading
                    ? Center(
                        child: Column(
                          children: [
                            CircularProgressIndicator(
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(buttonColor),
                              strokeWidth: 3,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Processing...',
                              style: TextStyle(
                                color: buttonColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: buttonColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color: buttonColor.withOpacity(0.5),
                                width: 1,
                              ),
                            ),
                            child: SliderTheme(
                              data: SliderThemeData(
                                trackHeight: 56,
                                activeTrackColor: buttonColor.withOpacity(0.2),
                                inactiveTrackColor: Colors.transparent,
                                thumbColor: buttonColor,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 24,
                                  pressedElevation: 8,
                                ),
                                overlayColor: buttonColor.withOpacity(0.2),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 30,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  Slider(
                                    value: _value,
                                    onChanged: (value) {
                                      debugPrint('Slider value: $value');
                                      setState(() {
                                        _value = value;
                                      });
                                    },
                                    onChangeEnd: (value) async {
                                      debugPrint(
                                          'Slider change ended. Value: $value');

                                      // For starting a trip (slide right)
                                      if (!_isCompleted && value >= 0.9) {
                                        debugPrint('Starting trip...');
                                        setState(() {
                                          _isCompleted = true;
                                          _value = 1.0;
                                        });
                                        try {
                                          await widget.onComplete();
                                          debugPrint(
                                              'Action completed successfully');
                                        } catch (e) {
                                          debugPrint('Action failed: $e');
                                          if (mounted) {
                                            setState(() {
                                              _isCompleted = false;
                                              _value = 0.0;
                                            });
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text('Error: $e'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      }
                                      // For ending a trip (slide left)
                                      else if (_isCompleted && value <= 0.1) {
                                        debugPrint('Ending trip...');
                                        setState(() {
                                          _isCompleted = false;
                                          _value = 0.0;
                                        });
                                        try {
                                          await widget.onComplete();
                                          debugPrint(
                                              'Action completed successfully');
                                        } catch (e) {
                                          debugPrint('Action failed: $e');
                                          if (mounted) {
                                            setState(() {
                                              _isCompleted = true;
                                              _value = 1.0;
                                            });
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text('Error: $e'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      } else {
                                        // Reset to the appropriate position
                                        setState(() {
                                          _value = _isCompleted ? 1.0 : 0.0;
                                        });
                                      }
                                    },
                                  ),
                                  Center(
                                    child: Text(
                                      'Slide to ${_isCompleted ? 'End' : 'Start'} Trip',
                                      style: TextStyle(
                                        color: buttonColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: _isCompleted ? 16 : null,
                                    left: _isCompleted ? null : 16,
                                    top: 0,
                                    bottom: 0,
                                    child: Center(
                                      child: Icon(
                                        _isCompleted
                                            ? Icons.stop_circle
                                            : Icons.play_circle,
                                        color: buttonColor,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                ],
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
    );
  }
}
