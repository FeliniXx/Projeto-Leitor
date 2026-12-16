import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/di/core_providers.dart';
import '../../../app/theme/reading_themes.dart';
import '../../ai_indexing/domain/llm_client.dart';
import '../../bookshelf/presentation/library_entrance_screen.dart';
import '../domain/curator_avatar_config.dart';
import 'widgets/curator_avatar_widget.dart';

/// Physiognomy and voice-tone customization screen for the Curator assistant.
class CuratorCustomizationScreen extends ConsumerStatefulWidget {
  const CuratorCustomizationScreen({super.key});

  @override
  ConsumerState<CuratorCustomizationScreen> createState() =>
      _CuratorCustomizationScreenState();
}

class _CuratorCustomizationScreenState
    extends ConsumerState<CuratorCustomizationScreen> {
  final TextEditingController _nameController = TextEditingController();
  CuratorAvatarConfig _config = const CuratorAvatarConfig();
  CuratorVoiceTone _voiceTone = CuratorVoiceTone.friendly;
  bool _hydrated = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref.read(curatorDaoProvider).updateProfile(
            name: _nameController.text,
            avatarConfigJson: _config.toJsonString(),
            voiceTone: _voiceTone.storageValue,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Personalidade do Curador salva.')),
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _previewEntrance() {
    final config = _config;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (routeContext) => LibraryEntranceScreen(
            avatarConfig: config,
            onFinished: () => Navigator.of(routeContext).pop(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(curatorProfileProvider);
    final profile = profileAsync.value;
    if (!_hydrated && profile != null) {
      _hydrated = true;
      _nameController.text = profile.name;
      _config = CuratorAvatarConfig.fromJsonString(profile.avatarConfigJson);
      _voiceTone = CuratorVoiceTone.fromStorage(profile.voiceTone);
    }

    final previewName =
        _nameController.text.trim().isEmpty ? 'Curador' : _nameController.text.trim();
    final sampleGreeting = switch (_voiceTone) {
      CuratorVoiceTone.friendly =>
        'Oi! Eu sou $previewName — pronto para encontrar conexões incríveis nos seus livros!',
      CuratorVoiceTone.academic =>
        '$previewName inicializado. Priorizo precisão bibliográfica e citações verificáveis.',
      CuratorVoiceTone.socratic =>
        'Sou $previewName. Qual pergunta central você quer testar nas suas leituras hoje?',
      CuratorVoiceTone.concise =>
        '$previewName ativo. Busca híbrida pronta em tópicos objetivos.',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Personalizar Curador'),
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.check),
            label: const Text('Salvar'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CuratorAvatarWidget(
                    config: _config,
                    expression: CuratorExpression.happy,
                    size: 96,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppPalettes.warmWoodLight,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: Text(
                        sampleGreeting,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _CharacterPicker(
            selected: _config.character,
            onSelect: (c) =>
                setState(() => _config = _config.copyWith(character: c)),
            onPreview: _previewEntrance,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nome do Curador',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 20),
          _ChipSection<CuratorBodyStyle>(
            title: 'Fisionomia / Corpo',
            values: CuratorBodyStyle.values,
            selected: _config.body,
            labelOf: (v) => v.label,
            onSelect: (v) => setState(() => _config = _config.copyWith(body: v)),
          ),
          _ChipSection<CuratorEyeStyle>(
            title: 'Olhos',
            values: CuratorEyeStyle.values,
            selected: _config.eyes,
            labelOf: (v) => v.label,
            onSelect: (v) => setState(() => _config = _config.copyWith(eyes: v)),
          ),
          _ChipSection<CuratorGlassesStyle>(
            title: 'Óculos',
            values: CuratorGlassesStyle.values,
            selected: _config.glasses,
            labelOf: (v) => v.label,
            onSelect: (v) =>
                setState(() => _config = _config.copyWith(glasses: v)),
          ),
          _ChipSection<CuratorHatStyle>(
            title: 'Acessório / Chapéu',
            values: CuratorHatStyle.values,
            selected: _config.hat,
            labelOf: (v) => v.label,
            onSelect: (v) => setState(() => _config = _config.copyWith(hat: v)),
          ),
          const SizedBox(height: 8),
          Text(
            'Cor de destaque',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: [
              for (final hex in const [
                '#9E7852',
                '#9B2C2C',
                '#2B5B84',
                '#2F5249',
                '#7C4D1E',
                '#5B3A70',
              ])
                ChoiceChip(
                  label: Text(hex),
                  avatar: CircleAvatar(
                    backgroundColor:
                        CuratorAvatarConfig(accentHex: hex).accentColor,
                  ),
                  selected: _config.accentHex == hex,
                  onSelected: (_) =>
                      setState(() => _config = _config.copyWith(accentHex: hex)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Tom de voz nas respostas',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          RadioGroup<CuratorVoiceTone>(
            groupValue: _voiceTone,
            onChanged: (v) {
              if (v != null) setState(() => _voiceTone = v);
            },
            child: Column(
              children: [
                for (final tone in CuratorVoiceTone.values)
                  RadioListTile<CuratorVoiceTone>(
                    value: tone,
                    title: Text(tone.label),
                    subtitle: Text(tone.description),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChipSection<T> extends StatelessWidget {
  const _ChipSection({
    required this.title,
    required this.values,
    required this.selected,
    required this.labelOf,
    required this.onSelect,
  });

  final String title;
  final List<T> values;
  final T selected;
  final String Function(T) labelOf;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in values)
                ChoiceChip(
                  label: Text(labelOf(item)),
                  selected: item == selected,
                  onSelected: (_) => onSelect(item),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Entrance characters as portraits; the selected one opens the library.
class _CharacterPicker extends StatelessWidget {
  const _CharacterPicker({
    required this.selected,
    required this.onSelect,
    required this.onPreview,
  });

  final CuratorCharacter selected;
  final ValueChanged<CuratorCharacter> onSelect;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Personagem da abertura',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            TextButton.icon(
              key: const Key('character-preview'),
              onPressed: onPreview,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Ver abertura'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final character in CuratorCharacter.values)
              Semantics(
                button: true,
                selected: character == selected,
                label: character.label,
                child: GestureDetector(
                  key: Key('character-${character.storageValue}'),
                  onTap: () => onSelect(character),
                  child: SizedBox(
                    width: 76,
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              width: 2,
                              color: character == selected
                                  ? scheme.primary
                                  : Colors.transparent,
                            ),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              character.portraitAsset,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stack) => const SizedBox(
                                width: 64,
                                height: 64,
                                child: Icon(Icons.person_outline),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          character.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
