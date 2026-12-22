/// La politique de réessai automatique des lectures (bonus E1).
library;

import '../donnees/erreurs_taches.dart';

/// Attend [delai] : `Future.delayed` dans l'application, une fonction qui
/// enregistre les délais sans attendre dans les tests.
typedef Attente = Future<void> Function(Duration delai);

Future<void> _attendreVraiment(Duration delai) => Future<void>.delayed(delai);

/// Une lecture qui échoue par transport ou par panne (5xx) est réessayée au
/// plus [maxReessais] fois, avec un délai qui double entre deux essais :
/// [delaiInitial], puis 2 × [delaiInitial], puis 4 × [delaiInitial].
///
/// Ne sont jamais réessayés : un refus (4xx, la même requête serait refusée
/// de nouveau), une réponse illisible (le service répondrait la même chose),
/// ni une écriture (un POST répété pourrait créer deux tâches si la première
/// réponse s'est perdue ; c'est l'utilisateur qui décide de recommencer).
class PolitiqueReessai {
  const PolitiqueReessai({
    this.maxReessais = 3,
    this.delaiInitial = const Duration(milliseconds: 500),
    this.attendre = _attendreVraiment,
  });

  /// Aucun réessai : le premier échec est affiché.
  static const aucune = PolitiqueReessai(maxReessais: 0);

  final int maxReessais;
  final Duration delaiInitial;

  /// Injectée : les tests n'attendent pas réellement.
  final Attente attendre;

  /// Le délai avant le réessai numéro [numero] (à partir de 1).
  Duration delaiAvant(int numero) => delaiInitial * (1 << (numero - 1));

  /// Vrai pour un échec passager, qu'un nouvel essai peut résoudre.
  bool doitReessayer(ErreurTaches erreur) => switch (erreur) {
    EchecTransport() || PanneService() => true,
    Refus() || ReponseIllisible() => false,
  };
}
