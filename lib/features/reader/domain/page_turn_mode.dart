/// Page transition animations available in the PDF reader viewport.
enum PageTurnMode {
  curl,
  slideHorizontal,
  slideVertical,
  none;

  String get storageValue {
    return switch (this) {
      PageTurnMode.curl => 'curl',
      PageTurnMode.slideHorizontal => 'slide_horizontal',
      PageTurnMode.slideVertical => 'slide_vertical',
      PageTurnMode.none => 'none',
    };
  }

  static PageTurnMode fromStorage(String? raw) {
    return switch (raw) {
      'slide_horizontal' => PageTurnMode.slideHorizontal,
      'slide_vertical' => PageTurnMode.slideVertical,
      'none' => PageTurnMode.none,
      _ => PageTurnMode.curl,
    };
  }

  String get label {
    return switch (this) {
      PageTurnMode.curl => 'Animado (Dobra de folha)',
      PageTurnMode.slideHorizontal => 'Deslize Horizontal',
      PageTurnMode.slideVertical => 'Rolagem Vertical',
      PageTurnMode.none => 'Sem animação',
    };
  }

  String get shortLabel {
    return switch (this) {
      PageTurnMode.curl => 'Animado',
      PageTurnMode.slideHorizontal => 'Horizontal',
      PageTurnMode.slideVertical => 'Vertical',
      PageTurnMode.none => 'Instantâneo',
    };
  }

  String get description {
    return switch (this) {
      PageTurnMode.curl =>
        'A folha dobra pelo canto e vira como num livro, ao arrastar ou tocar nas laterais.',
      PageTurnMode.slideHorizontal =>
        'Deslize lateral suave em modo retrato ou página dupla em paisagem.',
      PageTurnMode.slideVertical =>
        'Fluxo contínuo de cima para baixo ideal para leitura corrida.',
      PageTurnMode.none =>
        'Troca instantânea sem transição animada, ideal para telas e-ink.',
    };
  }
}
