/// L'état de l'application : la seule source de vérité des tâches.
///
/// Ne connaît ni HTTP ni les widgets : il reçoit un [DepotTaches] et prévient
/// les écrans par [notifyListeners].
library;

import 'package:flutter/foundation.dart';

import '../donnees/depot_taches.dart';
import '../donnees/erreurs_taches.dart';
import '../modele/taches.dart';
import 'reessai.dart';

/// Les quatre états de la liste. Un seul à la fois : « chargement et erreur »
/// ne peut pas être représenté.
sealed class EtatListe {
  const EtatListe();
}

/// Un réessai automatique (E1) : son numéro, le nombre maximal, et l'échec
/// qui l'a provoqué.
typedef Reessai = ({int numero, int max, ErreurTaches cause});

/// Une lecture de la liste est en cours. Pendant un réessai automatique,
/// [reessai] dit lequel et pourquoi : c'est toujours un chargement, l'échec
/// n'est pas (encore) l'état de l'écran.
final class EtatChargement extends EtatListe {
  const EtatChargement({this.reessai});

  final Reessai? reessai;
}

/// Le service n'a aucune tâche.
final class EtatVide extends EtatListe {
  const EtatVide();
}

/// Les tâches confirmées par le service (jamais vide).
final class EtatDonnees extends EtatListe {
  EtatDonnees(List<Tache> taches) : taches = List.unmodifiable(taches);

  final List<Tache> taches;
}

/// La dernière lecture a échoué.
final class EtatErreur extends EtatListe {
  const EtatErreur(this.erreur);

  final ErreurTaches erreur;
}

enum Filtre {
  toutes('Toutes', 'Aucune tâche'),
  aFaire('À faire', 'Aucune tâche à faire'),
  faites('Faites', 'Aucune tâche faite');

  const Filtre(this.libelle, this.messageVide);

  final String libelle;
  final String messageVide;
}

class TachesVM extends ChangeNotifier {
  TachesVM(
    this._depot, {
    this._reessai = const PolitiqueReessai(),
    this._cocheOptimiste = false,
  });

  final DepotTaches _depot;
  final PolitiqueReessai _reessai;
  bool _cocheOptimiste;

  EtatListe _etat = const EtatChargement();
  Filtre _filtre = Filtre.toutes;
  final Set<String> _enCours = {};
  ({Tache tache, int position})? _derniereSuppression;
  Future<void>? _chargement;
  bool _detruit = false;

  EtatListe get etat => _etat;
  Filtre get filtre => _filtre;

  /// Vrai si la coche s'affiche avant la réponse du service (E2) ; faux pour
  /// la mise à jour confirmée (C2).
  bool get cocheOptimiste => _cocheOptimiste;

  /// Les tâches confirmées (vide hors de l'état « données »).
  List<Tache> get taches => switch (_etat) {
    EtatDonnees(:final taches) => taches,
    _ => const [],
  };

  /// Les tâches affichées avec le filtre choisi.
  List<Tache> get visibles => switch (_filtre) {
    Filtre.toutes => taches,
    Filtre.aFaire => aFaire(taches),
    Filtre.faites => [
      for (final tache in taches)
        if (tache.faite) tache,
    ],
  };

  ({int faites, int total}) get resume => bilan(taches);

  int nombreEnRetard(DateTime aujourdhui) => taches
      .where((tache) => estEnRetard(tache, aujourdhui: aujourdhui))
      .length;

  /// La tâche d'identifiant [id], ou null si elle n'existe plus.
  Tache? tache(String id) =>
      taches.where((tache) => tache.id == id).firstOrNull;

  /// Vrai pendant une opération sur la tâche [id] : on ne la relance pas.
  bool enCours(String id) => _enCours.contains(id);

  void choisirFiltre(Filtre filtre) {
    _filtre = filtre;
    _notifier();
  }

  void choisirCocheOptimiste(bool optimiste) {
    _cocheOptimiste = optimiste;
    _notifier();
  }

  /// Lit la liste sur le service : chargement, puis vide, données ou erreur.
  /// Un appel pendant une lecture en cours attend cette lecture.
  Future<void> charger() => _chargement ??= _charger().whenComplete(() {
    _chargement = null;
  });

  Future<void> _charger() async {
    if (_etat is! EtatChargement) {
      _etat = const EtatChargement();
      _notifier();
    }
    for (var numero = 0; ; numero++) {
      try {
        _etat = _etatAvec(await _depot.lister());
        break;
      } on ErreurTaches catch (erreur) {
        if (numero >= _reessai.maxReessais || !_reessai.doitReessayer(erreur)) {
          _etat = EtatErreur(erreur);
          break;
        }
        // E1 : échec passager, nouvel essai après un délai qui double.
        final prochain = numero + 1;
        _etat = EtatChargement(
          reessai: (numero: prochain, max: _reessai.maxReessais, cause: erreur),
        );
        _notifier();
        await _reessai.attendre(_reessai.delaiAvant(prochain));
        if (_detruit) {
          return;
        }
      }
    }
    _notifier();
  }

  /// Coche ou décoche [tache] (PUT) ; null si le service a confirmé.
  ///
  /// Confirmée (C2) : l'état ne change qu'avec la tâche reçue du service.
  /// Optimiste (E2) : la tâche cochée est affichée tout de suite ; un échec
  /// restaure [tache], la version d'avant.
  Future<ErreurTaches?> cocher(Tache tache) {
    final cochee = tache.copyWith(faite: !tache.faite);
    if (!_cocheOptimiste) {
      return remplacer(cochee);
    }
    return _operation(tache.id, () async {
      _remplacerDansEtat(cochee);
      _notifier();
      try {
        _remplacerDansEtat(await _depot.remplacer(cochee));
      } on ErreurTaches {
        _remplacerDansEtat(tache); // retour arrière
        rethrow;
      }
    });
  }

  void _remplacerDansEtat(Tache tache) => _modifierTaches(
    (taches) => [for (final t in taches) t.id == tache.id ? tache : t],
  );

  /// Remplace [tache] sur le service (PUT), puis dans l'état avec la tâche
  /// reçue. Renvoie l'erreur en cas d'échec : l'état est alors inchangé.
  Future<ErreurTaches?> remplacer(Tache tache) =>
      _operation(tache.id, () async {
        _remplacerDansEtat(await _depot.remplacer(tache));
      });

  /// Crée [brouillon] sur le service (POST) et ajoute la tâche reçue, avec
  /// l'identifiant attribué par le service.
  Future<ErreurTaches?> ajouter(Tache brouillon) async {
    try {
      final creee = await _depot.creer(brouillon);
      _modifierTaches((taches) => [...taches, creee]);
      _notifier();
      return null;
    } on ErreurTaches catch (erreur) {
      return erreur;
    }
  }

  /// Supprime [tache] sur le service (DELETE) ; elle ne quitte l'état
  /// qu'après la confirmation. Elle peut ensuite être restaurée par
  /// [annulerSuppression].
  Future<ErreurTaches?> supprimer(Tache tache) =>
      _operation(tache.id, () async {
        await _depot.supprimer(tache.id);
        final position = taches.indexWhere((t) => t.id == tache.id);
        _derniereSuppression = (tache: tache, position: position);
        _modifierTaches(
          (taches) => [
            for (final t in taches)
              if (t.id != tache.id) t,
          ],
        );
      });

  /// Recrée la dernière tâche supprimée (POST) à son ancienne place. Le
  /// service lui attribue un nouvel identifiant.
  Future<ErreurTaches?> annulerSuppression() async {
    final suppression = _derniereSuppression;
    if (suppression == null) {
      return null;
    }
    _derniereSuppression = null;
    return _operation(suppression.tache.id, () async {
      final recreee = await _depot.creer(suppression.tache);
      _modifierTaches((taches) {
        final position = suppression.position.clamp(0, taches.length);
        return [...taches]..insert(position, recreee);
      });
    });
  }

  /// Exécute une opération sur la tâche [id], une seule à la fois. Un échec
  /// laisse l'état inchangé et est renvoyé ; une tâche introuvable (404)
  /// provoque un rechargement de la liste.
  Future<ErreurTaches?> _operation(
    String id,
    Future<void> Function() action,
  ) async {
    if (!_enCours.add(id)) {
      return null;
    }
    _notifier();
    try {
      await action();
      return null;
    } on ErreurTaches catch (erreur) {
      if (erreur case Refus(statut: 404)) {
        await charger();
      }
      return erreur;
    } finally {
      _enCours.remove(id);
      _notifier();
    }
  }

  /// Applique [modifier] à la liste confirmée, si une liste est affichée.
  void _modifierTaches(List<Tache> Function(List<Tache> taches) modifier) {
    if (_etat case EtatVide() || EtatDonnees()) {
      _etat = _etatAvec(modifier(taches));
    }
  }

  EtatListe _etatAvec(List<Tache> taches) =>
      taches.isEmpty ? const EtatVide() : EtatDonnees(taches);

  void _notifier() {
    if (!_detruit) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _detruit = true;
    super.dispose();
  }
}
