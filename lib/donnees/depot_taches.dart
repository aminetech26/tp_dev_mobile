/// Le dépôt : la source des tâches pour l'état de l'application.
library;

import '../modele/taches.dart';
import 'erreurs_taches.dart';
import 'service_taches.dart';

/// Ce que l'état de l'application attend d'une source de tâches. Chaque
/// méthode ne lève que des [ErreurTaches]. Les tests la remplacent par un
/// faux dépôt en mémoire.
abstract interface class DepotTaches {
  /// Toutes les tâches, dans l'ordre du service.
  Future<List<Tache>> lister();

  /// Crée [tache] (son identifiant est ignoré) et renvoie la tâche créée, avec
  /// l'identifiant attribué par le service.
  Future<Tache> creer(Tache tache);

  /// Remplace la tâche de même identifiant et renvoie la tâche enregistrée.
  Future<Tache> remplacer(Tache tache);

  /// Supprime la tâche d'identifiant [id].
  Future<void> supprimer(String id);
}

/// Le dépôt réel : les tâches vivent sur le service REST.
class DepotTachesRest implements DepotTaches {
  DepotTachesRest(this._service);

  final ServiceTaches _service;

  @override
  Future<List<Tache>> lister() => _service.lister();

  @override
  Future<Tache> creer(Tache tache) => _service.creer(tache);

  @override
  Future<Tache> remplacer(Tache tache) => _service.remplacer(tache);

  @override
  Future<void> supprimer(String id) => _service.supprimer(id);
}
