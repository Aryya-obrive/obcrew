import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/earnings_models.dart';
import '../../../domain/entities/partner_type.dart';

/// Highly interactive, modern, and animated earnings chart for Drivers and Mechanics.
/// Supports tapping bars, horizontal scrub drag, animated transitions,
/// and live telemetry inspection.
class InteractiveEarningsChart extends StatefulWidget {
  final List<ChartDataPoint> points;
  final PartnerType partnerType;
  final ValueChanged<ChartDataPoint>? onSelected;

  const InteractiveEarningsChart({
    super.key,
    required this.points,
    this.partnerType = PartnerType.driver,
    this.onSelected,
  });

  @override
  State<InteractiveEarningsChart> createState() => _InteractiveEarningsChartState();
}

class _InteractiveEarningsChartState extends State<InteractiveEarningsChart> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _resetSelection();
  }

  @override
  void didUpdateWidget(covariant InteractiveEarningsChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _resetSelection();
    }
  }

  void _resetSelection() {
    if (widget.points.isEmpty) {
      _selectedIndex = 0;
      return;
    }
    // Prefer the item with isHighlight flag, otherwise select the last or peak item
    final highlightIndex = widget.points.indexWhere((p) => p.isHighlight);
    if (highlightIndex != -1) {
      _selectedIndex = highlightIndex;
    } else {
      _selectedIndex = (widget.points.length - 1).clamp(0, widget.points.length - 1);
    }
  }

  void _selectIndex(int index) {
    if (widget.points.isEmpty) return;
    final clamped = index.clamp(0, widget.points.length - 1);
    if (_selectedIndex != clamped) {
      setState(() => _selectedIndex = clamped);
      if (widget.onSelected != null) {
        widget.onSelected!(widget.points[clamped]);
      }
    }
  }

  void _handleTouch(Offset localPosition, double chartWidth) {
    if (widget.points.isEmpty || chartWidth <= 0) return;
    final double itemWidth = chartWidth / widget.points.length;
    final int touchedIndex = (localPosition.dx / itemWidth).floor().clamp(0, widget.points.length - 1);
    _selectIndex(touchedIndex);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return Container(
        height: 180,
        alignment: Alignment.center,
        child: const Text(
          'No telemetry data available for this timeframe',
          style: TextStyle(
            fontFamily: 'HelveticaNeue',
            fontSize: 11,
            color: Color(0xFF78857F),
          ),
        ),
      );
    }

    final selectedPoint = widget.points[_selectedIndex.clamp(0, widget.points.length - 1)];
    final maxAmount = widget.points.map((p) => p.amount).reduce((a, b) => a > b ? a : b);
    final effectiveMax = maxAmount > 0 ? maxAmount : 1.0;
    final isDriver = widget.partnerType == PartnerType.driver;
    final volumeUnit = isDriver ? 'Trips' : 'Jobs';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── 1. Interactive Tooltip & Live Inspection Header ────────────────
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0x38839D92),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFFA3B197),
              width: 1.1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Left: Full Date/Period Label & Amount
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selectedPoint.fullLabel,
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF78857F),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            selectedPoint.formattedAmount,
                            style: const TextStyle(
                              fontFamily: 'HelveticaNeue',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2A2720),
                              letterSpacing: 0.3,
                            ),
                          ),
                          if (selectedPoint.volume > 0) ...[
                            const SizedBox(width: 8),
                            Text(
                              'avg ₹ ${(selectedPoint.amount / selectedPoint.volume).toStringAsFixed(0)} / ${isDriver ? 'trip' : 'job'}',
                              style: const TextStyle(
                                fontFamily: 'HelveticaNeue',
                                fontSize: 9.5,
                                color: Color(0xFF78857F),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Right: Volume Pill Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFD5E24A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF2A2720).withValues(alpha: 0.25)),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2A2720).withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDriver ? Icons.directions_car_rounded : Icons.handyman_rounded,
                      size: 13,
                      color: const Color(0xFF2A2720),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${selectedPoint.volume} $volumeUnit',
                      style: const TextStyle(
                        fontFamily: 'HelveticaNeue',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2A2720),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // ── 2. Interactive Bars & Grid Canvas ──────────────────────────────
        Container(
          width: double.infinity,
          height: 165,
          padding: const EdgeInsets.only(top: 10, bottom: 6, left: 4, right: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0x38839D92),
              width: 1.1,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final chartWidth = constraints.maxWidth;
              const labelAreaHeight = 24.0;
              const gapHeight = 6.0;
              final chartHeight = constraints.maxHeight - labelAreaHeight - gapHeight;
              final barWidth = _calculateBarWidth(widget.points.length, chartWidth);
              final isDense = widget.points.length > 7;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => _handleTouch(details.localPosition, chartWidth),
                onHorizontalDragUpdate: (details) => _handleTouch(details.localPosition, chartWidth),
                child: Stack(
                  children: [
                    // Faint horizontal reference lines
                    Positioned.fill(
                      bottom: labelAreaHeight + gapHeight,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildGridLine(),
                          _buildGridLine(),
                          _buildGridLine(),
                        ],
                      ),
                    ),

                    // Interactive Bar Columns
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(widget.points.length, (index) {
                        final point = widget.points[index];
                        final isSelected = index == _selectedIndex;
                        final ratio = (point.amount / effectiveMax).clamp(0.04, 1.0);
                        final barHeight = (chartHeight * ratio).clamp(6.0, chartHeight - 4.0);

                        return Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              // The Bar Track & Filled Column
                              SizedBox(
                                height: chartHeight,
                                child: Stack(
                                  alignment: Alignment.bottomCenter,
                                  children: [
                                    // Subtle background track
                                    Container(
                                      width: barWidth,
                                      height: chartHeight,
                                      decoration: BoxDecoration(
                                        color: AppColors.formCard,
                                        borderRadius: BorderRadius.circular(barWidth / 2),
                                      ),
                                    ),

                                    // Active animated filled bar
                                    AnimatedContainer(
                                      duration: const Duration(milliseconds: 320),
                                      curve: Curves.easeOutCubic,
                                      width: barWidth,
                                      height: barHeight,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(barWidth / 2),
                                        gradient: isSelected
                                            ? const LinearGradient(
                                                begin: Alignment.topCenter,
                                                end: Alignment.bottomCenter,
                                                colors: [
                                                  Color(0xFFD5E24A),
                                                  Color(0xFFBAC930),
                                                ],
                                              )
                                            : null,
                                        color: isSelected
                                            ? null
                                            : const Color(0xFF2A2720).withValues(alpha: 0.24),
                                        border: isSelected
                                            ? Border.all(
                                                color: const Color(0xFF2A2720).withValues(alpha: 0.45),
                                                width: 1,
                                              )
                                            : null,
                                        boxShadow: isSelected
                                            ? [
                                                BoxShadow(
                                                  color: const Color(0xFF2A2720).withValues(alpha: 0.22),
                                                  blurRadius: 7,
                                                  offset: const Offset(0, 3),
                                                ),
                                              ]
                                            : null,
                                      ),
                                    ),

                                    // Top highlight dot for active selection
                                    if (isSelected)
                                      Positioned(
                                        bottom: barHeight - (barWidth > 10 ? 4 : 2),
                                        child: Container(
                                          width: (barWidth * 0.6).clamp(3.5, 7.0),
                                          height: (barWidth * 0.6).clamp(3.5, 7.0),
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF2A2720),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              const SizedBox(height: gapHeight),

                              // X-Axis Label with selected indicator (guaranteed single line)
                              SizedBox(
                                height: labelAreaHeight,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        point.label,
                                        maxLines: 1,
                                        style: TextStyle(
                                          fontFamily: 'HelveticaNeue',
                                          fontSize: isDense
                                              ? (isSelected ? 8.0 : 7.0)
                                              : (isSelected ? 9.5 : 8.5),
                                          fontWeight: isSelected ? FontWeight.w900 : FontWeight.w600,
                                          color: isSelected
                                              ? const Color(0xFF2A2720)
                                              : const Color(0xFF78857F),
                                          height: 1.0,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    AnimatedOpacity(
                                      duration: const Duration(milliseconds: 200),
                                      opacity: isSelected ? 1.0 : 0.0,
                                      child: Container(
                                        width: isDense ? 3.0 : 4.0,
                                        height: isDense ? 3.0 : 4.0,
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF2A2720),
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGridLine() {
    return Container(
      width: double.infinity,
      height: 1,
      color: const Color(0x38839D92),
    );
  }

  double _calculateBarWidth(int pointCount, double totalWidth) {
    if (pointCount <= 4) return 24.0;
    if (pointCount <= 7) return 18.0;
    if (pointCount <= 10) return 14.0;
    return 10.0;
  }
}

