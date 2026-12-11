// Compiled once to JavaScript. Node runs the same owner rules as Flutter.
import 'dart:convert';
import 'dart:js_interop';

import '../lib/domain/club.dart';
import '../lib/domain/gym_workspace.dart';

@JS('globalThis.bilvokOwnerValidate')
external set ownerValidator(JSFunction value);

JSString validate(JSString input) {
  try {
    final request = jsonDecode(input.toDart);
    final now = DateTime.parse(request['now']);
    final club = restoreGym(
      GymBrand.fromJson(request['brand']),
      request['events'],
      now,
    );
    ensure(
      request['date'] == club.dt,
      'The business date changed. Refresh the gym.',
    );
    final command = Map<String, dynamic>.from(request['command']);
    command['clock'] = hh(now.hour * 60 + now.minute);
    club.apply(command, 'Owner');
    return jsonEncode({'command': command}).toJS;
  } on FormatException catch (e) {
    return jsonEncode({'error': e.message}).toJS;
  } catch (_) {
    return '{"error":"Invalid gym command."}'.toJS;
  }
}

void main() {
  ownerValidator = validate.toJS;
}
