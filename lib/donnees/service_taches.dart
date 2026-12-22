/// La seule classe qui parle HTTP au service des tâches et manipule du JSON.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modele/taches.dart';
import 'erreurs_taches.dart';

/// Client du service REST des tâches. Sans état : il reçoit son client HTTP,
/// l'adresse de base et le délai d'attente, et ne garde rien entre deux
/// requêtes. Chaque échec devient une [ErreurTaches].
class ServiceTaches {
  ServiceTaches({
    required this.client,
    required Uri adresse,
    this.delai = const Duration(seconds: 10),
  }) : _adresse = adresse.path.endsWith('/')
           ? adresse
           : adresse.replace(path: '${adresse.path}/');

  /// Le client HTTP, injecté (un MockClient dans les tests).
  final http.Client client;
  final Uri _adresse;

  /// Délai d'attente de chaque requête. 10 s par défaut : bien au-delà d'une
  /// réponse normale (quelques ms) ou lente (3 s, scénario « lent »), mais
  /// assez court pour qu'un service bloqué (30 s) soit signalé.
  final Duration delai;

  Uri get _taches => _adresse.resolve('taches');
  Uri _tache(String id) =>
      _adresse.resolve('taches/${Uri.encodeComponent(id)}');

  static const _enTetesJson = {
    'content-type': 'application/json; charset=utf-8',
  };

  /// GET /taches : la liste des tâches (200).
  Future<List<Tache>> lister() async {
    final reponse = await _envoyer(() => client.get(_taches));
    _attendre(reponse, 200);
    final json = _decoder(reponse);
    if (json is! List<Object?>) {
      throw const ReponseIllisible('un tableau de tâches est attendu');
    }
    return [for (final element in json) _lireTache(element)];
  }

  /// POST /taches : crée la tâche (201) et renvoie celle du service, avec
  /// l'identifiant qu'il a attribué. L'identifiant de [tache] n'est pas envoyé.
  Future<Tache> creer(Tache tache) async {
    final corps = tacheVersJson(tache)..remove('id');
    final reponse = await _envoyer(
      () =>
          client.post(_taches, headers: _enTetesJson, body: jsonEncode(corps)),
    );
    _attendre(reponse, 201);
    return _lireTache(_decoder(reponse));
  }

  /// PUT /taches/{id} : remplace toute la tâche (200) et renvoie celle
  /// enregistrée par le service.
  Future<Tache> remplacer(Tache tache) async {
    final reponse = await _envoyer(
      () => client.put(
        _tache(tache.id),
        headers: _enTetesJson,
        body: jsonEncode(tacheVersJson(tache)),
      ),
    );
    _attendre(reponse, 200);
    return _lireTache(_decoder(reponse));
  }

  /// DELETE /taches/{id} : supprime la tâche (204, sans corps).
  Future<void> supprimer(String id) async {
    final reponse = await _envoyer(() => client.delete(_tache(id)));
    _attendre(reponse, 204);
  }

  /// Envoie la requête avec le délai d'attente ; l'absence de réponse
  /// devient un [EchecTransport].
  Future<http.Response> _envoyer(
    Future<http.Response> Function() requete,
  ) async {
    try {
      return await requete().timeout(delai);
    } on TimeoutException {
      throw EchecTransport(
        'pas de réponse après ${delai.inMilliseconds} ms',
        delaiDepasse: true,
      );
    } on http.ClientException catch (e) {
      throw EchecTransport(e.message);
    }
  }

  /// Vérifie le statut : tout autre statut que celui du succès devient une
  /// erreur typée.
  void _attendre(http.Response reponse, int succes) {
    final statut = reponse.statusCode;
    if (statut == succes) {
      return;
    }
    if (statut == 400 || statut == 404) {
      throw Refus(statut, _messageService(reponse));
    }
    if (statut >= 500 && statut < 600) {
      throw PanneService(statut, _messageService(reponse));
    }
    throw ReponseIllisible('statut inattendu : $statut (attendu : $succes)');
  }

  /// Le message `erreur` du corps, ou le statut s'il est illisible.
  String _messageService(http.Response reponse) {
    try {
      if (jsonDecode(utf8.decode(reponse.bodyBytes)) case {
        'erreur': final String message,
      }) {
        return message;
      }
    } on FormatException {
      // Corps illisible : on se contente du statut.
    }
    return 'statut ${reponse.statusCode}';
  }

  /// Décode les octets de la réponse en UTF-8, puis le JSON.
  Object? _decoder(http.Response reponse) {
    try {
      return jsonDecode(utf8.decode(reponse.bodyBytes));
    } on FormatException catch (e) {
      throw ReponseIllisible('JSON illisible : ${e.message}');
    }
  }

  /// Vérifie la forme d'une tâche et la type avec [tacheDepuisJson].
  Tache _lireTache(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const ReponseIllisible('un objet tâche est attendu');
    }
    try {
      return tacheDepuisJson(json);
    } on FormatException catch (e) {
      throw ReponseIllisible('tâche hors contrat : ${e.message}');
    }
  }
}
