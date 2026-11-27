import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../../domain/repositories/reserva_repository.dart';
import '../../domain/repositories/servicio_repository.dart';
import '../viewmodels/reserva_viewmodel.dart';
import '../viewmodels/servicio_viewmodel.dart';
import '../views/inicio_view.dart';
import '../views/reserva_view.dart';

class AppRoutes {
  static const inicio = '/';
  static const reserva = '/reserva';

  static Widget buildApp({
    required ReservaRepository reservaRepository,
    required ServicioRepository servicioRepository,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ReservaViewModel(reservaRepository)..cargarReservas(),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ServicioViewModel(servicioRepository)..cargarServicios(),
        ),
      ],
      child: MaterialApp(
        title: 'Servicios Universitarios',
        debugShowCheckedModeBanner: false,
        locale: const Locale('es'),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('es')],
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF173B5E))
              .copyWith(
                primary: const Color(0xFF173B5E),
                secondary: const Color(0xFFD8A64A),
                surface: Colors.white,
              ),
          useMaterial3: true,
          scaffoldBackgroundColor: const Color(0xFFF3F6F8),
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF3F6F8),
            foregroundColor: Color(0xFF173B5E),
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: false,
          ),
          bottomNavigationBarTheme: const BottomNavigationBarThemeData(
            backgroundColor: Colors.white,
            elevation: 12,
            selectedItemColor: Color(0xFF173B5E),
            unselectedItemColor: Color(0xFF8793A0),
            selectedLabelStyle: TextStyle(fontWeight: FontWeight.w700),
            unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        initialRoute: inicio,
        routes: {
          inicio: (_) => const InicioView(),
          reserva: (context) {
            final servicio = ModalRoute.of(context)?.settings.arguments;
            return ReservaView(servicio: servicio is String ? servicio : '');
          },
        },
      ),
    );
  }
}
