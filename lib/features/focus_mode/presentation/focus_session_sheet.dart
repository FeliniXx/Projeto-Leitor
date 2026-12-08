import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../domain/focus_session_controller.dart';

/// Pomodoro bottom sheet. The timer never depends on DND: a denied permission or
/// native failure only changes the banner, never the countdown.
class FocusSessionSheet extends ConsumerStatefulWidget {
  const FocusSessionSheet({super.key, this.bookId});

  final String? bookId;

  @override
  ConsumerState<FocusSessionSheet> createState() => _FocusSessionSheetState();
}

class _FocusSessionSheetState extends ConsumerState<FocusSessionSheet>
    with WidgetsBindingObserver {
  late final FocusSessionController _controller;
  int _minutes = 25;
  bool _useSystemDnd = true;

  @override
  void initState() {
    super.initState();
    _controller = ref.read(focusSessionControllerProvider);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the system settings screen: re-check DND permission and clock.
    if (state == AppLifecycleState.resumed) {
      unawaited(_controller.refresh());
      unawaited(_controller.retryDnd());
    }
  }

  static String _format(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final state =
        ref.watch(focusSessionStateProvider).value ?? _controller.state;
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Modo Foco', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (state.isActive) ..._runningBody(state, theme) else ..._idleBody(state, theme),
            if (state.phase != FocusPhase.idle) _DndBanner(
              state: state,
              onOpenSettings: _controller.openPermissionSettings,
              onRetry: _controller.retryDnd,
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _idleBody(FocusSessionState state, ThemeData theme) {
    return [
      if (state.phase == FocusPhase.completed)
        _ResultNote(
          icon: Icons.check_circle_outline,
          text: 'Sessão concluída: ${state.elapsedSeconds ~/ 60} min de foco registrados.',
        ),
      if (state.phase == FocusPhase.cancelled)
        _ResultNote(
          icon: Icons.info_outline,
          text: 'Sessão cancelada após ${_format(state.elapsedSeconds)} (tempo registrado).',
        ),
      Wrap(
        spacing: 8,
        children: [
          for (final m in const [15, 25, 45, 60])
            ChoiceChip(
              label: Text('$m min'),
              selected: _minutes == m,
              onSelected: (_) => setState(() => _minutes = m),
            ),
        ],
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Silenciar com Não Perturbe'),
        subtitle: const Text(
          'Android: ativa o modo prioritário e restaura o estado anterior ao terminar.',
        ),
        value: _useSystemDnd,
        onChanged: (v) => setState(() => _useSystemDnd = v),
      ),
      FilledButton.icon(
        onPressed: () {
          _controller.reset();
          unawaited(
            _controller.start(
              plannedMinutes: _minutes,
              bookId: widget.bookId,
              useSystemDnd: _useSystemDnd,
            ),
          );
        },
        icon: const Icon(Icons.timer_outlined),
        label: const Text('Iniciar foco'),
      ),
    ];
  }

  List<Widget> _runningBody(FocusSessionState state, ThemeData theme) {
    final progress = state.plannedSeconds == 0
        ? 0.0
        : state.elapsedSeconds / state.plannedSeconds;
    return [
      Center(
        child: Text(
          _format(state.remainingSeconds),
          style: theme.textTheme.displayMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
      const SizedBox(height: 8),
      LinearProgressIndicator(value: progress.clamp(0.0, 1.0)),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => unawaited(
                state.phase == FocusPhase.paused
                    ? _controller.resume()
                    : _controller.pause(),
              ),
              icon: Icon(
                state.phase == FocusPhase.paused
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded,
              ),
              label: Text(
                state.phase == FocusPhase.paused ? 'Retomar' : 'Pausar',
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextButton.icon(
              onPressed: () => unawaited(_controller.cancel()),
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('Cancelar'),
            ),
          ),
        ],
      ),
    ];
  }
}

class _ResultNote extends StatelessWidget {
  const _ResultNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _DndBanner extends StatelessWidget {
  const _DndBanner({
    required this.state,
    required this.onOpenSettings,
    required this.onRetry,
  });

  final FocusSessionState state;
  final Future<void> Function() onOpenSettings;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, String text, bool showActions, Color color) =
        switch (state.dnd) {
      DndState.active => (
          Icons.do_not_disturb_on_outlined,
          'Não Perturbe ativo. Será restaurado ao pausar, cancelar ou concluir.',
          false,
          Colors.green.shade700,
        ),
      DndState.permissionDenied => (
          Icons.lock_outline,
          'Acesso ao Não Perturbe não concedido. O cronômetro segue normalmente, '
              'mas as notificações não serão silenciadas.',
          true,
          Colors.orange.shade800,
        ),
      DndState.unsupported => (
          Icons.phone_iphone,
          'Este sistema não permite que o app ative o Não Perturbe. No iOS, '
              'adicione o Filtro de Foco "Modo Leitura" em Ajustes ▸ Foco.',
          false,
          Colors.blueGrey,
        ),
      DndState.error => (
          Icons.error_outline,
          'Não foi possível alterar o Não Perturbe. O cronômetro não foi afetado.',
          false,
          Colors.orange.shade800,
        ),
      DndState.restored => (
          Icons.restore,
          'Não Perturbe restaurado para o estado anterior.',
          false,
          Colors.blueGrey,
        ),
      DndState.userChanged => (
          Icons.person_outline,
          'Você alterou o Não Perturbe durante o foco; mantivemos sua escolha.',
          false,
          Colors.blueGrey,
        ),
      DndState.notRequested => (
          Icons.notifications_active_outlined,
          'Sem silenciamento do sistema nesta sessão.',
          false,
          Colors.blueGrey,
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 8),
                  Expanded(child: Text(text)),
                ],
              ),
              if (showActions && state.phase == FocusPhase.running)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: () => unawaited(onOpenSettings()),
                        child: const Text('Conceder acesso'),
                      ),
                      TextButton(
                        onPressed: () => unawaited(onRetry()),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
