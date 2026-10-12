import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/isometric_map/presentation/screens/ancient_settlement_screen.dart';

class IsometricMapView extends ConsumerStatefulWidget {
  const IsometricMapView({super.key});

  @override
  ConsumerState<IsometricMapView> createState() => _IsometricMapViewState();
}

class _IsometricMapViewState extends ConsumerState<IsometricMapView> {
  @override
  Widget build(BuildContext context) {
    return const AncientSettlementScreen();
  }
}


