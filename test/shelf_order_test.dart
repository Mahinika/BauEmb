import 'package:bau_emb/domain/shelf_order.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('siffror jämförs som tal: H2 före H10', () {
    final shelves = ['H10', 'H2', 'H1'];
    shelves.sort(compareShelfLabels);
    expect(shelves, ['H1', 'H2', 'H10']);
  });

  test('blandade namn sorteras naturligt', () {
    final shelves = ['Gång 2', 'Hylla 10', 'Hylla 4', 'Gång 1'];
    shelves.sort(compareShelfLabels);
    expect(shelves, ['Gång 1', 'Gång 2', 'Hylla 4', 'Hylla 10']);
  });

  test('saknad hylla hamnar sist', () {
    final shelves = ['Hylla 4', '', null, 'H1'];
    shelves.sort(compareShelfLabels);
    expect(shelves.last, isNull);
    expect(shelves.first, 'H1');
  });

  test('versaler och mellanslag spelar ingen roll', () {
    expect(compareShelfLabels(' hylla 4 ', 'HYLLA 4'), 0);
  });

  test('lika prefix men längre namn sorteras efter', () {
    expect(compareShelfLabels('H1', 'H1b'), lessThan(0));
  });
}
