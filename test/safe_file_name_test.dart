import 'package:flutter_test/flutter_test.dart';
import 'package:configsch_mobile_app/core/utils/safe_file_name.dart';

void main() {
  group('safeFileName', () {
    test('leaves ordinary names alone', () {
      expect(safeFileName('Anatomy notes (week 3).pdf'),
          'Anatomy notes (week 3).pdf');
    });

    test('replaces characters Windows rejects', () {
      expect(safeFileName('Test: Part 1? <draft>.docx'),
          'Test_ Part 1_ _draft_.docx');
      expect(safeFileName('a/b\\c|d*e"f.pdf'), 'a_b_c_d_e_f.pdf');
    });

    test('removes trailing dots and spaces', () {
      expect(safeFileName('report. . '), 'report');
    });

    test('avoids reserved device names', () {
      expect(safeFileName('CON.txt'), '_CON.txt');
      expect(safeFileName('nul'), '_nul');
      expect(safeFileName('console.txt'), 'console.txt');
    });

    test('never returns an empty name', () {
      expect(safeFileName(''), 'file');
      expect(safeFileName('...'), 'file');
    });
  });

  group('safeLocalPath', () {
    test('cleans only the file name', () {
      expect(safeLocalPath('C:\\Users\\me\\Docs/12_Quiz: 1.pdf'),
          'C:\\Users\\me\\Docs/12_Quiz_ 1.pdf');
      expect(safeLocalPath('/data/user/0/files/a?b.pdf'),
          '/data/user/0/files/a_b.pdf');
    });

    test('handles a bare file name', () {
      expect(safeLocalPath('a:b.pdf'), 'a_b.pdf');
    });
  });
}
