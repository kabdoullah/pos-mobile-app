import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Corps JSON.
typedef Json = Map<String, dynamic>;

/// Faux serveur des tests d'intégration : répond aux envois de la file de
/// synchronisation comme `/api/v1`, en mémoire. Rien ne sort du téléphone.
///
/// [offline] coupe le réseau : chaque appel échoue alors comme sans connexion.
class FakeServer implements HttpClientAdapter {
  /// Réseau coupé.
  bool offline = false;

  /// Enregistrements acceptés, dans l'ordre d'arrivée (une ligne par envoi :
  /// un doublon se voit).
  final List<({String kind, Json body})> received = [];

  final Map<String, int> _receipts = {};
  Json? _session;

  /// Corps reçus pour [kind] : `open`, `sale`, `movement`, `return`, `close`.
  List<Json> of(String kind) => [
    for (final r in received)
      if (r.kind == kind) r.body,
  ];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'réseau coupé par le test',
      );
    }
    final bytes = <int>[
      if (requestStream != null)
        await for (final chunk in requestStream) ...chunk,
    ];
    final body = bytes.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(utf8.decode(bytes)) as Json;
    final answer = _answer(options.method, options.uri.path, body);
    return ResponseBody.fromString(
      jsonEncode(answer ?? {'code': 'NOT_FOUND', 'detail': 'absent'}),
      answer == null ? 404 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  Json? _answer(String method, String path, Json body) {
    final now = DateTime.now().toUtc().toIso8601String();
    final route = '$method ${path.replaceFirst('/api/v1/', '')}';
    switch (route) {
      case 'GET sync/changes':
        return {
          'products': <Object>[],
          'sales': <Object>[],
          'has_more': false,
          'server_time': now,
        };
      case 'GET cash-sessions':
        return {'items': <Object>[], 'has_more': false};
      case 'POST sync/sales':
        return _batch(body['sales'] as List, 'sale', 'receipt_number');
      case 'POST sync/returns':
        return _batch(body['returns'] as List, 'return', 'return_number');
      case 'POST sync/activity':
        return {
          'results': [
            for (final e in body['events'] as List)
              {'id': (e as Json)['id'], 'status': 'created'},
          ],
        };
      case 'POST cash-sessions':
        received.add((kind: 'open', body: body));
        return _session = {...body, 'status': 'open'}..remove('opening_count');
    }
    if (route.startsWith('POST cash-sessions/')) {
      if (path.endsWith('/movements')) {
        received.add((kind: 'movement', body: body));
        return {...body, 'session_id': _session!['id'], 'synced_at': now};
      }
      if (path.endsWith('/close')) {
        received.add((kind: 'close', body: body));
        final expected = body['client_expected_amount'];
        return {
          'session': {
            ..._session!,
            ...body,
            'status': 'closed',
            'expected_amount': expected,
          }..remove('closing_count'),
          'movements': <Object>[],
          'summary': {
            'opening_amount': _session!['opening_amount'],
            for (final k in const [
              'cash_sales',
              'mobile_money_sales',
              'cash_in',
              'cash_out',
              'cash_refunds',
              'late_impact',
            ])
              k: '0',
            'cash_sales_count': 0,
            'expected_amount': expected,
            'server_recalculated': false,
          },
        };
      }
    }
    return null;
  }

  /// Un numéro par enregistrement ; un renvoi garde le sien.
  Json _batch(List<dynamic> items, String kind, String number) => {
    'processed': items.length,
    'results': [
      for (final item in items.cast<Json>())
        {
          'id': item['id'],
          'status': _receipts.containsKey(item['id'])
              ? 'already_exists'
              : 'created',
          number: _number(kind, item),
        },
    ],
  };

  int _number(String kind, Json item) {
    received.add((kind: kind, body: item));
    return _receipts.putIfAbsent(
      item['id'] as String,
      () => of(kind).map((i) => i['id']).toSet().length,
    );
  }
}
