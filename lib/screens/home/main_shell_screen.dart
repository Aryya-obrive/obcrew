import 'package:flutter/material.dart';
import '../../core/widgets/obcrew_bottom_nav.dart';
import '../../domain/entities/partner_type.dart';
import '../my_trips/my_trips_screen.dart';
import '../earnings/earnings_tab_screen.dart';
import '../jobs/jobs_screen.dart';
import '../profile/profile_tab_screen.dart';
import 'home_screen.dart';

class MainShellScreen extends StatefulWidget {
  final PartnerType partnerType;
  final String partnerName;
  final int initialIndex;

  const MainShellScreen({
    super.key,
    this.partnerType = PartnerType.driver,
    this.partnerName = 'Rajesh',
    this.initialIndex = 0,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        partnerType: widget.partnerType,
        partnerName: widget.partnerName,
      ),
      JobsScreen(partnerType: widget.partnerType),
      MyTripsScreen(
        partnerType: widget.partnerType,
        partnerName: widget.partnerName,
      ),
      EarningsTabScreen(partnerType: widget.partnerType),
      ProfileTabScreen(
        partnerType: widget.partnerType,
        partnerName: widget.partnerName,
      ),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: ObcrewBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}
