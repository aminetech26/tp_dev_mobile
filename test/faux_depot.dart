import 'dart:async';
import 'dart:convert';

import 'package:mes_taches/donnees/depot_taches.dart';
import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/modele/taches.dart';

import 'donnees_exemple.dart';

/// Les six tâches d'exemple du TP 1 (les mêmes que le service au départ).
List<Tache> tachesExemple() => [
  for (final document in jsonDecode(tachesExempleJson) as List<Object?>)
    tacheDepuisJson(document! as Map<String, Object?>),
];

/// Un faux dépôt, sans HTTP : des tâches en mémoire, et des échecs à la
/// demande. Un objet neuf par test.
class FauxDepot implements DepotTaches {
  FauxDepot([List<Tache>? taches]) : taches = taches ?? tachesExemple();

  /// Les tâches « côté service ».
  final List<Tache> taches;

  /// Levée par le prochain appel, puis oubliée.
  ErreurTaches? prochainEchec;

  /// Levées, dans l'ordre, par les appels suivants (après [prochainEchec]) :
  /// pour provoquer plusieurs échecs de suite (réessais, E1).
  final echecsSuivants = <ErreurTaches>[];

  /// Si non nul, chaque appel attend sa complétion (état « chargement »).
  Completer<void>? attente;

  /// Le journal des appels reçus, par exemple `remplacer t2`.
  final appels = <String>[];

  var _prochainNumero = 7;

  Future<void> _recevoir(String appel) async {
    appels.add(appel);
    final attente = this.attente;
    if (attente != null) {
      await attente.future;
    }
    final echec = prochainEchec;
    if (echec != null) {
      prochainEchec = null;
      throw echec;
    }
    if (echecsSuivants.isNotEmpty) {
      throw echecsSuivants.removeAt(0);
    }
  }

  int _position(String id) {
    final position = taches.indexWhere((tache) => tache.id == id);
    if (position == -1) {
      throw Refus(404, 'tâche introuvable : $id');
    }
    return position;
  }

  @override
  Future<List<Tache>> lister() async {
    await _recevoir('lister');
    return List.of(taches);
  }

  @override
  Future<Tache> creer(Tache tache) async {
    await _recevoir('creer');
    final creee = Tache(
      id: 't${_prochainNumero++}',
      titre: tache.titre,
      priorite: tache.priorite,
      echeance: tache.echeance,
      note: tache.note,
      faite: tache.faite,
    );
    taches.add(creee);
    return creee;
  }

  @override
  Future<Tache> remplacer(Tache tache) async {
    await _recevoir('remplacer ${tache.id}');
    taches[_position(tache.id)] = tache;
    return tache;
  }

  @override
  Future<void> supprimer(String id) async {
    await _recevoir('supprimer $id');
    taches.removeAt(_position(id));
  }
}
