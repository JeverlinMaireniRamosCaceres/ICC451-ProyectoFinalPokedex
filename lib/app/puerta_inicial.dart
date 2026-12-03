import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers/preferencias_provider.dart';
import 'main_screen.dart';
import 'onboarding_page.dart';

// Decide que se ve al abrir la app: la introduccion la primera vez, despues la app
// Si ya se vio, empieza directo en MainScreen, asi no estorba al reabrir
class PuertaInicial extends ConsumerStatefulWidget {
  const PuertaInicial({super.key});

  @override
  ConsumerState<PuertaInicial> createState() => _PuertaInicialState();
}

class _PuertaInicialState extends ConsumerState<PuertaInicial> {
  static const _clave = 'onboardingVisto';

  // Se lee una sola vez, las preferencias ya estan cargadas desde main
  late bool _visto = ref.read(preferenciasProvider).getBool(_clave) ?? false;

  void _terminar() {
    setState(() => _visto = true);
    unawaited(ref.read(preferenciasProvider).setBool(_clave, true));
  }

  @override
  Widget build(BuildContext context) {
    return _visto ? const MainScreen() : OnboardingPage(alTerminar: _terminar);
  }
}