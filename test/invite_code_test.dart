import 'package:flutter_test/flutter_test.dart';

import 'package:kinly/features/family/data/family_repository.dart';

void main() {
  group('normalizeInviteCode', () {
    test('uppercases a lowercase code', () {
      expect(normalizeInviteCode('abc123'), 'ABC123');
    });

    test('trims leading and trailing whitespace', () {
      expect(normalizeInviteCode('  abc123  '), 'ABC123');
    });

    test('leaves an already-normalized code unchanged', () {
      expect(normalizeInviteCode('XYZ789'), 'XYZ789');
    });

    test('handles mixed case with internal characters intact', () {
      expect(normalizeInviteCode('aB3xZ9'), 'AB3XZ9');
    });
  });
}
