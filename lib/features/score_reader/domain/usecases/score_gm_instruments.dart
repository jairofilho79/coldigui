import 'package:soundfont_kit/soundfont_kit.dart';

/// Instrumento recomendado para atalho rápido no mixer (sem coro e sem violão).
class ScoreQuickInstrument {
  const ScoreQuickInstrument({
    required this.program,
    required this.ptLabel,
    required this.enLabel,
  });

  final int program;
  final String ptLabel;
  final String enLabel;

  String label({required bool isPortuguese}) =>
      isPortuguese ? ptLabel : enLabel;
}

/// Atalhos rápidos curados para ensaio e culto (Grand Piano como padrão).
const List<ScoreQuickInstrument> kScoreQuickInstruments = [
  ScoreQuickInstrument(
    program: 0,
    ptLabel: 'Piano',
    enLabel: 'Piano',
  ),
  ScoreQuickInstrument(
    program: 4,
    ptLabel: 'Elétrico',
    enLabel: 'E.Piano',
  ),
  ScoreQuickInstrument(
    program: 19,
    ptLabel: 'Órgão',
    enLabel: 'Organ',
  ),
  ScoreQuickInstrument(
    program: 73,
    ptLabel: 'Flauta',
    enLabel: 'Flute',
  ),
  ScoreQuickInstrument(
    program: 40,
    ptLabel: 'Violino',
    enLabel: 'Violin',
  ),
];

/// Nomes amigáveis em português para os 128 programas General MIDI (0–127).
const List<String> _ptGmNames = [
  // 0–7: Piano
  'Piano Acústico (Grand)',
  'Piano Brilhante',
  'Piano Elétrico Grand',
  'Piano Honky-Tonk',
  'Piano Elétrico 1',
  'Piano Elétrico 2',
  'Cravo',
  'Clavinete',
  // 8–15: Percussão cromática
  'Celesta',
  'Glockenspiel',
  'Caixa de Música',
  'Vibrafone',
  'Marimba',
  'Xilofone',
  'Sinos Tubulares',
  'Saltério (Dulcimer)',
  // 16–23: Órgão
  'Órgão Hammond',
  'Órgão Percussivo',
  'Órgão Rock',
  'Órgão de Tubos',
  'Harmônio',
  'Acordeão',
  'Gaita',
  'Bandoneon',
  // 24–31: Violão e Guitarra
  'Violão Nylon',
  'Violão Aço',
  'Guitarra Jazz',
  'Guitarra Limpa',
  'Guitarra Abafada',
  'Guitarra Overdrive',
  'Guitarra Distorção',
  'Harmônicos de Guitarra',
  // 32–39: Baixo
  'Baixo Acústico',
  'Baixo Elétrico (Dedos)',
  'Baixo Elétrico (Palheta)',
  'Baixo Fretless',
  'Slap Bass 1',
  'Slap Bass 2',
  'Synth Bass 1',
  'Synth Bass 2',
  // 40–47: Cordas
  'Violino',
  'Viola',
  'Violoncelo',
  'Contrabaixo',
  'Cordas Tremolo',
  'Cordas Pizzicato',
  'Harpa Orquestral',
  'Tímpanos',
  // 48–55: Conjuntos
  'Conjunto de Cordas 1',
  'Conjunto de Cordas 2',
  'Synth Strings 1',
  'Synth Strings 2',
  'Coro Aahs',
  'Voz Oohs',
  'Voz Sintetizada',
  'Hit Orquestral',
  // 56–63: Metais
  'Trompete',
  'Trombone',
  'Tuba',
  'Trompete com Surdina',
  'Trompa',
  'Seção de Metais',
  'Synth Brass 1',
  'Synth Brass 2',
  // 64–71: Palhetas
  'Sax Soprano',
  'Sax Alto',
  'Sax Tenor',
  'Sax Barítono',
  'Oboé',
  'Corne Inglês',
  'Fagote',
  'Clarinete',
  // 72–79: Sopros
  'Flautim (Piccolo)',
  'Flauta',
  'Flauta Doce',
  'Flauta de Pã',
  'Garrafa Soprada',
  'Shakuhachi',
  'Assobio',
  'Ocarina',
  // 80–87: Synth Lead
  'Lead 1 (Onda Quadrada)',
  'Lead 2 (Dente de Serra)',
  'Lead 3 (Calíope)',
  'Lead 4 (Chiff)',
  'Lead 5 (Charang)',
  'Lead 6 (Voz)',
  'Lead 7 (Quintas)',
  'Lead 8 (Baixo + Lead)',
  // 88–95: Synth Pad
  'Pad 1 (New Age)',
  'Pad 2 (Quente)',
  'Pad 3 (Polysynth)',
  'Pad 4 (Coro)',
  'Pad 5 (Arco)',
  'Pad 6 (Metálico)',
  'Pad 7 (Halo)',
  'Pad 8 (Sweep)',
  // 96–103: Efeitos Synth
  'FX 1 (Chuva)',
  'FX 2 (Trilha)',
  'FX 3 (Cristal)',
  'FX 4 (Atmosfera)',
  'FX 5 (Brilho)',
  'FX 6 (Goblins)',
  'FX 7 (Ecos)',
  'FX 8 (Sci-Fi)',
  // 104–111: Étnicos
  'Sitar',
  'Banjo',
  'Shamisen',
  'Koto',
  'Kalimba',
  'Gaita de Foles',
  'Rabeca',
  'Shanai',
  // 112–119: Percussão
  'Sininho',
  'Agogô',
  'Tambor de Aço',
  'Bloco de Madeira',
  'Taiko',
  'Tom Melódico',
  'Bateria Synth',
  'Prato Reverso',
  // 120–127: Efeitos sonoros
  'Ruído de Trastes',
  'Sopro',
  'Ondas do Mar',
  'Canto de Pássaros',
  'Telefone',
  'Helicóptero',
  'Aplausos',
  'Tiro',
];

/// Rótulo legível de instrumento GM (0-based) mantendo o código `GMxxx`.
String scoreGmInstrumentLabel(int program, {required bool isPortuguese}) {
  final index = program.clamp(0, 127);
  final code = 'GM${(index + 1).toString().padLeft(3, '0')}';
  final name = isPortuguese
      ? _ptGmNames[index]
      : GeneralMidi.instrumentNames[index];
  return '$name · $code';
}
