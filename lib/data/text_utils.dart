/// Minuscules sans accents, pour chercher « ecarte » et trouver « Écarté ».
String foldText(String s) {
  const from = 'àâäáéèêëîïíôöóùûüúçœ';
  const to = 'aaaaeeeeiiiooouuuuco';
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}
