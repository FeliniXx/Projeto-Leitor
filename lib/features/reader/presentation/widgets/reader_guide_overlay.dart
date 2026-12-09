import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/reading_themes.dart';

/// Quick onboarding & refresher guide shown on first reading session or after
/// 14+ days away from reading, reminding the user of full-screen gestures.
class ReaderGuideOverlay extends StatelessWidget {
  const ReaderGuideOverlay({
    super.key,
    required this.onDismiss,
  });

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Material(
        key: const ValueKey('reader-guide-overlay'),
        color: Colors.black.withValues(alpha: 0.76),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF5E6),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFF7A5636),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.auto_stories_rounded,
                            color: AppPalettes.ribbonRed,
                            size: 24,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Guia Rápido de Leitura',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: AppPalettes.inkPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'A leitura abre em tela cheia para máxima concentração.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppPalettes.inkPrimary.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _GuideRow(
                        icon: Icons.touch_app_outlined,
                        title: 'Toque no centro da página',
                        subtitle:
                            'Exibe ou oculta o cabeçalho (voltar, título, ferramentas) e o rodapé de páginas.',
                      ),
                      const _GuideRow(
                        icon: Icons.swipe_outlined,
                        title: 'Bordas esquerda / direita',
                        subtitle:
                            'Toque nas laterais ou deslize para avançar e retroceder páginas.',
                      ),
                      const _GuideRow(
                        icon: Icons.brightness_6_outlined,
                        title: 'Arraste vertical na borda esquerda',
                        subtitle: 'Ajusta o brilho diretamente durante a leitura.',
                      ),
                      const _GuideRow(
                        icon: Icons.menu_book_outlined,
                        title: 'Toque longo em uma palavra',
                        subtitle:
                            'Abre o dicionário offline e permite perguntar ao Curador.',
                      ),
                      const _GuideRow(
                        icon: Icons.draw_outlined,
                        title: 'S Pen, Áudio (TTS) & Perfil de Cor',
                        subtitle:
                            'Disponíveis no cabeçalho ao tocar no centro da página.',
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        key: const ValueKey('btn-dismiss-reader-guide'),
                        onPressed: onDismiss,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Entendi, começar leitura'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFEADBC3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFF5D3A1F)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppPalettes.inkPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.8,
                    height: 1.25,
                    color: AppPalettes.inkPrimary.withValues(alpha: 0.76),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
