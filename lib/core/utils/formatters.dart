/// Helper format data yang digunakan bersama oleh aplikasi.
abstract final class AppFormatters {
  /// Memformat nominal angka ke format Rupiah Indonesia, misalnya `Rp 1.290.000`.
  static String formatRupiah(int nominal, {String prefix = 'Rp '}) {
    final absVal = nominal.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < absVal.length; i++) {
      final posFromRight = absVal.length - i;
      buffer.write(absVal[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buffer.write('.');
      }
    }
    return '${nominal < 0 ? '-' : ''}$prefix$buffer';
  }

  /// Memformat [DateTime] menjadi string tanggal & jam zona WIB.
  static String formatWib(DateTime tanggal) {
    const List<String> bulan = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final wib = tanggal.toUtc().add(const Duration(hours: 7));
    final dd = wib.day.toString().padLeft(2, '0');
    final mm = bulan[wib.month - 1];
    final hh = wib.hour.toString().padLeft(2, '0');
    final min = wib.minute.toString().padLeft(2, '0');
    return '$dd $mm ${wib.year}, $hh:$min WIB';
  }
}
