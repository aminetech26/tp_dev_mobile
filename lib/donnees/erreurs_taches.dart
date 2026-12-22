/// Les échecs typés de l'accès aux tâches : toute requête qui n'aboutit pas
/// lève l'une de ces erreurs, jamais une exception brute.
library;

/// Un échec d'accès aux tâches. Quatre familles, et un message lisible pour
/// l'utilisateur, défini ici seulement ([message]).
sealed class ErreurTaches implements Exception {
  const ErreurTaches(this.detail);

  /// Le détail technique, pour le développeur (journal, tests).
  final String detail;

  /// Le message affiché à l'utilisateur.
  String get message => switch (this) {
    EchecTransport(delaiDepasse: true) =>
      'Le service ne répond pas (délai dépassé). Réessayez plus tard.',
    EchecTransport() =>
      'Service injoignable : vérifiez qu\'il est lancé et son adresse.',
    Refus(statut: 404) => 'Cette tâche n\'existe plus sur le service.',
    Refus(:final messageService) =>
      'Le service a refusé la demande : $messageService',
    PanneService(:final statut) =>
      'Le service est en panne (erreur $statut). Réessayez plus tard.',
    ReponseIllisible() => 'Le service a envoyé une réponse illisible.',
  };

  @override
  String toString() => '$runtimeType: $detail';
}

/// Aucune réponse : serveur arrêté, mauvaise adresse, CORS, ou délai dépassé.
final class EchecTransport extends ErreurTaches {
  const EchecTransport(super.detail, {this.delaiDepasse = false});

  final bool delaiDepasse;
}

/// Le service a répondu, mais refusé la requête (400 ou 404).
final class Refus extends ErreurTaches {
  const Refus(this.statut, this.messageService)
    : super('$statut : $messageService');

  final int statut;

  /// Le message `erreur` envoyé par le service.
  final String messageService;
}

/// Le service a répondu par une panne (5xx).
final class PanneService extends ErreurTaches {
  const PanneService(this.statut, String messageService)
    : super('$statut : $messageService');

  final int statut;
}

/// Une réponse qu'on ne sait pas lire : JSON tronqué, hors contrat, ou statut
/// inattendu.
final class ReponseIllisible extends ErreurTaches {
  const ReponseIllisible(super.detail);
}
