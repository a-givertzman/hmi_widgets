import 'dart:async';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:hmi_core/hmi_core.dart';
import 'package:hmi_core/hmi_core_app_settings.dart';
import 'package:hmi_widgets/src/charts/live_chart/chart_action_button.dart';
import 'package:hmi_widgets/src/charts/live_chart/live_chart.dart';
import 'package:hmi_widgets/src/charts/live_chart/live_axis.dart';
import 'package:hmi_widgets/src/charts/live_chart/live_chart_legend.dart';
import 'package:hmi_widgets/src/charts/live_chart/pause_switch.dart';
import 'package:hmi_widgets/src/charts/live_chart/show_dots_switch.dart';
import 'package:hmi_widgets/src/charts/live_chart/show_legend_switch.dart';

/// Displays [LiveChart] with [LiveChartLegend] and [ShowDotsSwitch].
class LiveChartWidget extends StatefulWidget {
  final bool _showButtons;
  final bool _showLegend;
  final bool _enableScroll;
  final bool _enablePlayOnDoubleTap;
  final bool _enableDotsOnLongPress;
  final double _legendWidth;
  final double? _minY;
  final double? _maxY;
  final double? _minX;
  final double? _maxX;
  final double? _yInterval;
  final double? _xInterval;
  final List<LiveAxis> _axes;
  final Duration _autoScrollDelay;
  ///
  const LiveChartWidget({
    super.key,
    required List<LiveAxis> axes,
    double? minY,
    double? maxY,
    double? minX,
    double? maxX,
    double? xInterval,
    double? yInterval,
    bool showLegend = true,
    bool showButtons = true,
    bool enableScroll = true,
    bool enablePlayOnDoubleTap = false,
    bool enableDotsOnLongPress = false,
    double legendWidth = 200,
    Duration autoScrollDelay = Duration.zero,
  }) : 
    _axes = axes,
    _minY = minY,
    _maxY = maxY,
    _minX = minX,
    _maxX = maxX,
    _xInterval = xInterval,
    _yInterval = yInterval,
    _legendWidth = legendWidth,
    _showButtons = showButtons,
    _showLegend = showLegend,
    _enableScroll = enableScroll,
    _enablePlayOnDoubleTap = enablePlayOnDoubleTap,
    _enableDotsOnLongPress = enableDotsOnLongPress,
    _autoScrollDelay = autoScrollDelay;
  //
  @override
  State<LiveChartWidget> createState() => _LiveChartWidgetState(
    axes: _axes,
    minY: _minY,
    maxY: _maxY,
    minX: _minX,
    maxX: _maxX,
    xInterval: _xInterval,
    yInterval: _yInterval,
    legendWidth: _legendWidth,
    showLegend: _showLegend,
    autoScrollDelay: _autoScrollDelay,
  );
}
///
class _LiveChartWidgetState extends State<LiveChartWidget> with SingleTickerProviderStateMixin {
  static final _log = const Log('_LiveChartState')..level = LogLevel.debug;
  static const _scrollSpeed = 22.5;
  static const _minXDelta = 1000.0;
  static const _maxXDelta = 300000.0;
  final double _legendWidth;
  final double? _minY;
  final double? _maxY;
  double? _minX;
  double? _maxX;
  late double _startMinX;
  late double _startMaxX;
  final double? _xInterval;
  final double? _yInterval;
  final Map<String, LiveAxis> _axesData = {};
  final Duration _autoScrollDelay;
  late final Map<String, List<FlSpot>> _points;
  late final StreamSubscription<DsDataPoint<double>> _subscription;
  late final Ticker _ticker;
  late final Timer _autoScrollDelayTimer;
  var _isAutoScrollStarted = false;
  bool _showLegend;
  ///
  _LiveChartWidgetState({
    required double? minY,
    required double? maxY,
    required double? minX,
    required double? maxX,
    required double? yInterval,
    required double? xInterval,
    required List<LiveAxis> axes,
    required double legendWidth,
    required bool showLegend,
    required Duration autoScrollDelay,
  }) : 
    _minY = minY,
    _maxY = maxY,
    _minX = minX,
    _maxX = maxX,
    _xInterval = xInterval,
    _yInterval = yInterval,
    _legendWidth = legendWidth,
    _showLegend = showLegend,
    _autoScrollDelay = autoScrollDelay 
  {
    for (final axisData in axes) {
      _axesData[axisData.signalName] = axisData;
    }
  }
  //
  @override
  void initState() {
    _log.debug('[.initState]');
    final now = DateTime.now();
    _minX ??= _getMinX(now);
    _maxX ??= _getMaxX(now);
    _startMinX = _minX!;
    _startMaxX = _maxX!;
    _ticker = createTicker((elapsed) {
      final elapsedX = elapsed.inMilliseconds;
      _maxX = _startMaxX + elapsedX;
      _minX = _startMinX + elapsedX;
      if (mounted) setState(() {return;});
    });
    _autoScrollDelayTimer = Timer(_autoScrollDelay, () {
      _isAutoScrollStarted = true;
      _ticker.start();
    });
    _points = _axesData.map((key, _) => MapEntry(key, []));
    _subscription = StreamMerged([
      for (final axisData in _axesData.values)
        axisData.stream,
    ]).stream.listen((event) {
      final eventName = event.name.name;
      final xValue = DateTime.parse(event.timestamp).millisecondsSinceEpoch.toDouble();
      final yValue = event.value;
      _points[eventName]!.add(FlSpot(xValue, yValue));
      if (_points[eventName]!.length > _axesData[eventName]!.bufferLength) {
        _points[eventName]!.removeAt(0);
      }
      if(!_isAutoScrollStarted) setState(() {return;});
    });
    super.initState();
  }
  //
  @override
  void dispose() {
    _autoScrollDelayTimer.cancel();
    _subscription.cancel();
    _ticker.dispose();
    super.dispose();
  }
  ///
  double _getMinX(DateTime now) => now.subtract(const Duration(seconds: 30))
    .millisecondsSinceEpoch.toDouble();
  ///
  double _getMaxX(DateTime now) => now.add(Duration.zero)
    .millisecondsSinceEpoch.toDouble();
    ///
  void _pauseChart() {
    setState(() {
      if (_autoScrollDelayTimer.isActive) {
        _autoScrollDelayTimer.cancel();
      }
      if (_ticker.isActive) {
        _ticker.stop();
      }
      if (!_subscription.isPaused) {
        _subscription.pause();
      }
    });
  }
  ///
  void _playChart() {
    final now = DateTime.now().millisecondsSinceEpoch.toDouble();
    final xRange = _maxX! - _minX!;
    setState(() {
      _startMaxX = _maxX = now;
      _startMinX =_minX = now - xRange;
      if (!_ticker.isActive) {
        _ticker.start();
      }
      if (_subscription.isPaused) {
        _subscription.resume();
      }
    });
  }
  //
  void _togglePlay(bool isPaused) => switch(isPaused) {
    true => _pauseChart(),
    false => _playChart(),
  };
  //
  void _toggleDots(bool showDots) {
    setState(() {
      for (final axisData in _axesData.values) {
        axisData.showDots = showDots;
      }
    });
  }
  //
  @override
  Widget build(BuildContext context) {
    final padding = const Setting('padding').toDouble;
    return Stack(
      children: [
        GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: widget._enableScroll ? (details) {
            _pauseChart();
            final delta = details.primaryDelta ?? 0;
            _log.debug('drag update: $delta');
            final shift = _scrollSpeed * delta;
            setState(() {
              _minX = _minX! - shift;
              _maxX = _maxX! - shift;
            });
          } : null,
          onDoubleTap: widget._enablePlayOnDoubleTap 
            ? () => _togglePlay(_ticker.isActive)
            : null,
          onLongPress: widget._enableDotsOnLongPress
            ? () => _toggleDots(!_axesData.values.every((axisData) => axisData.showDots))
            : null,
          child: AbsorbPointer(
            child: LiveChart(
              minX: _minX,
              maxX: _maxX,
              minY: _minY,
              maxY: _maxY,
              yInterval: _yInterval,
              xInterval: _xInterval ?? (_maxX! - _minX!) / 6.0,
              axesData: _axesData,
              points: _points,
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if(widget._showButtons)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Padding(
                      padding: EdgeInsets.all(padding),
                      child: ShowDotsSwitch(
                        isOn: _axesData.values.every((axisData) => axisData.showDots),
                        onChanged: _toggleDots,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(padding),
                      child: ShowLegendSwitch(
                        isOn: _showLegend, 
                        onChanged: (value) {
                          setState(() {
                            _showLegend = value;
                          });
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(padding),
                      child: ChartActionButton(
                        tooltip: 'Zoom out'.loc,
                        icon: const Icon(Icons.remove),
                        onPressed: _maxX! - _minX! < _maxXDelta 
                          ? () {
                            final isChartWasActive = _ticker.isActive;
                            _pauseChart();
                            setState(() {
                              double newMinX = _minX! - _computeTimeRangeStep(_maxX! - _minX!);
                              final newXDelta = _maxX! - newMinX;
                              newMinX = newXDelta < _maxXDelta ? newMinX : _maxX! - _maxXDelta;
                              _startMinX = newMinX;
                              _minX = newMinX;
                            });
                            if(isChartWasActive) {
                              _playChart();
                            }
                          } 
                          : null,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(padding),
                      child: ChartActionButton(
                        tooltip: 'Zoom in'.loc,
                        icon: const Icon(Icons.add),
                        onPressed: _maxX! - _minX! > _minXDelta 
                          ? () {
                            final isChartWasActive = _ticker.isActive;
                            _pauseChart();
                            setState(() {
                              double newMinX = _minX! + _computeTimeRangeStep(_maxX! - _minX!);
                              final newXDelta = _maxX! - newMinX;
                              newMinX = newXDelta > _minXDelta ? newMinX : _maxX! - _minXDelta;
                              _startMinX = newMinX;
                              _minX = newMinX;
                            });
                            if(isChartWasActive) {
                              _playChart();
                            }
                          } 
                          : null,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(padding),
                      child: PauseSwitch(
                        isOn: !_ticker.isActive, 
                        onChanged: _togglePlay,
                      ),
                    ),
                  ],
                ),
              if (_showLegend)
                LiveChartLegend(
                  legendWidth: _legendWidth,
                  axes: _axesData.values.toList(),
                  onChanged: (signal, isVisible) {
                    setState(() {
                      _axesData[signal]!.isVisible = isVisible;
                    });
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  double _computeTimeRangeStep(double currentTimeRange) {
    return 0.05 * currentTimeRange + 5000.0;
  }
}
