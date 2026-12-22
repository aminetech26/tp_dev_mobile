library;

enum Priorite {
  basse('low', 'Basse'),
  normale('normal', 'Normale'),
  haute('high', 'Haute');

  const Priorite(this.code, this.libelle);

  final String code;

  final String libelle;
}

sealed class Echeance {
  const Echeance();
}

final class SansEcheance extends Echeance {
  const SansEcheance();

  @override
  bool operator ==(Object other) => other is SansEcheance;

  @override
  int get hashCode => 0;
}

final class EcheanceDate extends Echeance {
  EcheanceDate(DateTime date)
    : date = DateTime(date.year, date.month, date.day);

  final DateTime date;

  @override
  bool operator ==(Object other) => other is EcheanceDate && other.date == date;

  @override
  int get hashCode => date.hashCode;
}

final class EcheanceHebdo extends Echeance {
  EcheanceHebdo(this.jour) {
    if (jour < DateTime.monday || jour > DateTime.sunday) {
      throw ArgumentError.value(jour, 'jour', 'doit être entre 1 et 7');
    }
  }

  final int jour;

  @override
  bool operator ==(Object other) =>
      other is EcheanceHebdo && other.jour == jour;

  @override
  int get hashCode => jour.hashCode;
}

class Tache {
  const Tache({
    required this.id,
    required this.titre,
    this.priorite = Priorite.normale,
    this.echeance = const SansEcheance(),
    this.note,
    this.faite = false,
  });

  final String id;
  final String titre;
  final Priorite priorite;
  final Echeance echeance;
  final String? note;
  final bool faite;

  Tache copyWith({
    String? titre,
    Priorite? priorite,
    Echeance? echeance,
    String? note,
    bool supprimerNote = false,
    bool? faite,
  }) {
    return Tache(
      id: id,
      titre: titre ?? this.titre,
      priorite: priorite ?? this.priorite,
      echeance: echeance ?? this.echeance,
      note: supprimerNote ? null : (note ?? this.note),
      faite: faite ?? this.faite,
    );
  }
}

Priorite? prioriteDepuisCode(String code) {
  for (final priorite in Priorite.values) {
    if (priorite.code == code) {
      return priorite;
    }
  }
  return null;
}

Tache tacheDepuisJson(Map<String, Object?> json) {
  final id = json['id'];
  if (id is! String || id.isEmpty) {
    throw FormatException('"id" doit être une chaîne non vide', json);
  }

  final titre = json['title'];
  if (titre is! String || titre.isEmpty) {
    throw FormatException('"title" doit être une chaîne non vide', json);
  }

  final code = json['priority'];
  if (code is! String) {
    throw FormatException('"priority" doit être une chaîne', json);
  }
  final priorite = prioriteDepuisCode(code);
  if (priorite == null) {
    throw FormatException('priorité inconnue : $code', json);
  }

  final faite = json['done'];
  if (faite is! bool) {
    throw FormatException('"done" doit être un booléen', json);
  }

  final due = json['due'];
  Echeance echeance = const SansEcheance();
  if (due != null) {
    if (due is! String) {
      throw FormatException('"due" doit être une chaîne', json);
    }
    echeance = EcheanceDate(_lireDate(due));
  }

  final note = json['note'];
  if (note != null && note is! String) {
    throw FormatException('"note" doit être une chaîne', json);
  }

  return Tache(
    id: id,
    titre: titre,
    priorite: priorite,
    echeance: echeance,
    note: note as String?,
    faite: faite,
  );
}

/// Le document JSON d'une tâche, au format du service : `id`, `title`,
/// `priority`, `done`, plus `due` (AAAA-MM-JJ) si l'échéance est datée et
/// `note` si la tâche a une note ; une clé facultative sans valeur est omise.
///
/// Lève une [ArgumentError] pour une échéance hebdomadaire, que le service ne
/// connaît pas.
Map<String, Object?> tacheVersJson(Tache tache) {
  final echeance = tache.echeance;
  final String? due = switch (echeance) {
    SansEcheance() => null,
    EcheanceDate(:final date) => _ecrireDate(date),
    EcheanceHebdo() => throw ArgumentError.value(
      echeance,
      'tache.echeance',
      'le service ne connaît pas les échéances hebdomadaires',
    ),
  };
  final note = tache.note;
  return {
    'id': tache.id,
    'title': tache.titre,
    'priority': tache.priorite.code,
    'done': tache.faite,
    'due': ?due,
    'note': ?note,
  };
}

String _ecrireDate(DateTime date) {
  final annee = date.year.toString().padLeft(4, '0');
  final mois = date.month.toString().padLeft(2, '0');
  final jour = date.day.toString().padLeft(2, '0');
  return '$annee-$mois-$jour';
}

DateTime _lireDate(String texte) {
  final morceaux = texte.split('-');
  if (morceaux.length != 3 ||
      morceaux[0].length != 4 ||
      morceaux[1].length != 2 ||
      morceaux[2].length != 2) {
    throw FormatException('date illisible (AAAA-MM-JJ attendu)', texte);
  }
  final annee = int.tryParse(morceaux[0]);
  final mois = int.tryParse(morceaux[1]);
  final jour = int.tryParse(morceaux[2]);
  if (annee == null || mois == null || jour == null) {
    throw FormatException('date illisible (AAAA-MM-JJ attendu)', texte);
  }
  final date = DateTime(annee, mois, jour);
  if (date.month != mois || date.day != jour) {
    throw FormatException('date inexistante', texte);
  }
  return date;
}

const _nomsDesJours = [
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
];

String libelleEcheance(Echeance echeance) {
  return switch (echeance) {
    SansEcheance() => 'sans échéance',
    EcheanceDate(:final date) => 'pour le ${date.day}/${date.month}',
    EcheanceHebdo(:final jour) => 'chaque ${_nomsDesJours[jour - 1]}',
  };
}

bool estEnRetard(Tache tache, {required DateTime aujourdhui}) {
  if (tache.faite) {
    return false;
  }
  final jour = DateTime(aujourdhui.year, aujourdhui.month, aujourdhui.day);
  return switch (tache.echeance) {
    SansEcheance() => false,
    EcheanceDate(:final date) => date.isBefore(jour),
    EcheanceHebdo() => false,
  };
}

({int faites, int total}) bilan(Iterable<Tache> taches) {
  var faites = 0;
  var total = 0;
  for (final tache in taches) {
    total++;
    if (tache.faite) {
      faites++;
    }
  }
  return (faites: faites, total: total);
}

List<Tache> aFaire(
  Iterable<Tache> taches, {
  Priorite auMoins = Priorite.basse,
}) {
  final resultat = <Tache>[];
  for (final tache in taches) {
    if (!tache.faite && tache.priorite.index >= auMoins.index) {
      resultat.add(tache);
    }
  }
  resultat.sort((a, b) {
    final parPriorite = b.priorite.index.compareTo(a.priorite.index);
    if (parPriorite != 0) {
      return parPriorite;
    }
    return a.titre.compareTo(b.titre);
  });
  return resultat;
}
