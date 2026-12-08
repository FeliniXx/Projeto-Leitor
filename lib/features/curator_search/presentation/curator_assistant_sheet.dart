import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../application/curator_voice_router.dart';
import '../domain/curator_avatar_config.dart';
import '../domain/wake_word_engine.dart';
import 'widgets/curator_avatar_widget.dart';

/// Quick Curator assistant sheet summoned by the Curator button or by saying
/// `"Hey, Curador!"`.
///
/// Always opens with the standardized greeting `"Olá, como posso ajudar?"` and
/// routes natural-language shelf filters or semantic search queries.
class CuratorAssistantSheet extends ConsumerStatefulWidget {
  const CuratorAssistantSheet({
    super.key,
    this.initialCommand,
    this.onOpenSemanticSearch,
  });

  final String? initialCommand;
  final ValueChanged<String>? onOpenSemanticSearch;

  @override
  ConsumerState<CuratorAssistantSheet> createState() =>
      _CuratorAssistantSheetState();
}

class _CuratorAssistantSheetState extends ConsumerState<CuratorAssistantSheet> {
  late final TextEditingController _commandController;
  CuratorExpression _expression = CuratorExpression.listening;
  String _feedback = kCuratorGreeting;

  @override
  void initState() {
    super.initState();
    _commandController =
        TextEditingController(text: widget.initialCommand ?? '');
    unawaited(_speakGreetingIfEnabled());
    final initial = widget.initialCommand?.trim() ?? '';
    if (initial.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _submitCommand(initial);
      });
    }
  }

  Future<void> _speakGreetingIfEnabled() async {
    final settings = ref.read(appSettingsProvider);
    if (!settings.curatorSpokenGreeting) return;
    try {
      await ref.read(ttsBridgeProvider).speak(kCuratorGreeting, language: 'pt-BR');
    } on MissingPluginException {
      // Optional audio greeting is safely ignored in headless/test environments.
    } catch (_) {
      // Best-effort spoken greeting.
    }
  }

  @override
  void dispose() {
    _commandController.dispose();
    super.dispose();
  }

  void _submitCommand(String raw) {
    final action = CuratorVoiceRouter.route(
      raw,
      currentFilter: ref.read(bookFilterProvider),
      shelves: ref.read(shelvesProvider).asData?.value ?? const [],
      authors: ref.read(distinctAuthorsProvider).asData?.value ?? const [],
      series: ref.read(distinctSeriesProvider).asData?.value ?? const [],
      tags: ref.read(distinctTagsProvider).asData?.value ?? const [],
    );

    if (action.kind == CuratorIntentKind.filterShelves &&
        action.filter != null) {
      ref.read(bookFilterProvider.notifier).update(action.filter!);
      setState(() {
        _expression = CuratorExpression.happy;
        _feedback = action.spokenFeedback;
      });
      return;
    }

    if (action.kind == CuratorIntentKind.clearFilters) {
      ref.read(bookFilterProvider.notifier).reset();
      setState(() {
        _expression = CuratorExpression.happy;
        _feedback = action.spokenFeedback;
      });
      return;
    }

    if (action.kind == CuratorIntentKind.semanticSearch &&
        action.searchQuery != null) {
      final query = action.searchQuery!;
      Navigator.of(context).pop();
      widget.onOpenSemanticSearch?.call(query);
      return;
    }

    setState(() {
      _expression = CuratorExpression.idle;
      _feedback = kCuratorGreeting;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(curatorProfileProvider).value;
    final avatarConfig = profile != null
        ? CuratorAvatarConfig.fromJsonString(profile.avatarConfigJson)
        : const CuratorAvatarConfig();
    final wakeEnabled = ref.watch(appSettingsProvider).enableWakeWord;

    return SafeArea(
      key: const ValueKey('curator-assistant-sheet'),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CuratorAvatarWidget(
                    config: avatarConfig,
                    expression: _expression,
                    size: 64,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.name ?? 'Curador',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppPalettes.warmWoodLight,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppPalettes.shelfLedge),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                kCuratorGreeting,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppPalettes.inkPrimary,
                                ),
                              ),
                              if (_feedback != kCuratorGreeting) ...[
                                const SizedBox(height: 4),
                                Text(
                                  _feedback,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppPalettes.inkPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (wakeEnabled)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Escuta offline "$kCuratorWakePhrase" ativa',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Fechar',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('curator-command-input'),
                controller: _commandController,
                textInputAction: TextInputAction.send,
                decoration: InputDecoration(
                  hintText:
                      'Ex.: "Mostrar Favoritos", "Autor Patrick", "Limpar filtros"...',
                  prefixIcon: const Icon(Icons.mic_none_rounded),
                  suffixIcon: IconButton(
                    key: const ValueKey('curator-command-send'),
                    tooltip: 'Enviar comando',
                    icon: const Icon(Icons.send_rounded),
                    onPressed: () => _submitCommand(_commandController.text),
                  ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: _submitCommand,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Mostrar Favoritos'),
                    onPressed: () => _submitCommand('Mostrar Favoritos'),
                  ),
                  ActionChip(
                    label: const Text('Mostrar Para Ler'),
                    onPressed: () => _submitCommand('Mostrar Para Ler'),
                  ),
                  ActionChip(
                    label: const Text('Limpar filtros'),
                    onPressed: () => _submitCommand('Limpar filtros'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
