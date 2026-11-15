import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_wandroid/data/models.dart';

void main() {
  test('ListKey equality and page offset', () {
    expect(const ListKey(ListKind.home), const ListKey(ListKind.home));
    expect(const ListKey(ListKind.home), isNot(const ListKey(ListKind.shares)));
    expect(const ListKey(ListKind.project).firstPage, 1);
    expect(const ListKey(ListKind.home).firstPage, 0);
  });
}
