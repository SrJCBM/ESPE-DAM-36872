import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/reserva_viewmodel.dart';

class ReservaView extends StatefulWidget {
  const ReservaView({super.key, required this.servicio});

  final String servicio;

  @override
  State<ReservaView> createState() => _ReservaViewState();
}

class _ReservaViewState extends State<ReservaView> {
  DateTime? _fecha;
  TimeOfDay? _hora;

  Future<void> _seleccionarFecha() async {
    final ahora = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fecha ?? ahora,
      firstDate: DateTime(ahora.year, ahora.month, ahora.day),
      lastDate: DateTime(ahora.year + 2),
      locale: const Locale('es'),
    );
    if (fecha != null) {
      setState(() => _fecha = fecha);
    }
  }

  Future<void> _seleccionarHora() async {
    final hora = await showTimePicker(
      context: context,
      initialTime: _hora ?? TimeOfDay.now(),
    );
    if (hora != null) {
      setState(() => _hora = hora);
    }
  }

  Future<void> _guardar() async {
    if (_fecha == null || _hora == null) return;

    final guardada = await context.read<ReservaViewModel>().guardar(
      servicio: widget.servicio,
      fecha: _fecha!,
      hora: _hora!.format(context),
    );
    if (!mounted) return;
    if (guardada) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reserva guardada correctamente.')),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReservaViewModel>();
    final servicioInvalido = widget.servicio.isEmpty;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Nueva reserva')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF173B5E), Color(0xFF285B7D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.event_available_rounded,
                        color: Color(0xFFF2C66D),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Flexible(
                      child: Text(
                        'RESERVA DE SERVICIO',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  servicioInvalido ? 'Servicio no válido' : widget.servicio,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Selecciona cuándo quieres utilizar este servicio.',
                  style: TextStyle(color: Colors.white70, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          Text(
            'Fecha y hora',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Escoge el momento que mejor te convenga.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 14),
          _SelectorReserva(
            icon: Icons.calendar_month_rounded,
            titulo: 'Fecha',
            valor: _fecha == null
                ? 'Seleccionar fecha'
                : _formatearFecha(_fecha!),
            onTap: servicioInvalido ? null : _seleccionarFecha,
          ),
          const SizedBox(height: 12),
          _SelectorReserva(
            icon: Icons.schedule_rounded,
            titulo: 'Hora',
            valor: _hora == null ? 'Seleccionar hora' : _hora!.format(context),
            onTap: servicioInvalido ? null : _seleccionarHora,
          ),
          if (viewModel.errorMessage != null) ...[
            const SizedBox(height: 16),
            Text(
              viewModel.errorMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed:
                servicioInvalido ||
                    _fecha == null ||
                    _hora == null ||
                    viewModel.isSaving
                ? null
                : _guardar,
            icon: viewModel.isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_rounded),
            label: const Text('Guardar reserva'),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.primary,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Icon(Icons.lock_outline_rounded, size: 15, color: Colors.black45),
              Text(
                'Se guardará en este dispositivo',
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectorReserva extends StatelessWidget {
  const _SelectorReserva({
    required this.icon,
    required this.titulo,
    required this.valor,
    required this.onTap,
  });

  final IconData icon;
  final String titulo;
  final String valor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE7EDF2)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        onTap: onTap,
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFE9F1FF),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(
          titulo,
          style: const TextStyle(fontSize: 12, color: Colors.black54),
        ),
        subtitle: Text(
          valor,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
        trailing: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF3D9),
            borderRadius: BorderRadius.circular(11),
          ),
          child: const Icon(
            Icons.arrow_forward_rounded,
            size: 16,
            color: Color(0xFF946817),
          ),
        ),
      ),
    );
  }
}

String _formatearFecha(DateTime fecha) =>
    '${fecha.day.toString().padLeft(2, '0')}/${fecha.month.toString().padLeft(2, '0')}/${fecha.year}';
