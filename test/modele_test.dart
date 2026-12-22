import 'package:flutter_test/flutter_test.dart';
import 'package:mes_taches/modele/taches.dart';

void main() {
  group('prioriteDepuisCode', () {
    // Les codes 'low', 'normal' et 'high' donnent la bonne priorité.
    test('les trois codes donnent les trois priorités', () {
      expect(prioriteDepuisCode('low'), Priorite.basse);
      expect(prioriteDepuisCode('normal'), Priorite.normale);
      expect(prioriteDepuisCode('high'), Priorite.haute);
    });

    // Un code inconnu ou mal écrit donne null.
    test('un code inconnu donne null', () {
      expect(prioriteDepuisCode('High'), isNull);
      expect(prioriteDepuisCode(''), isNull);
      expect(prioriteDepuisCode('urgent'), isNull);
    });

    // Chaque priorité a son libellé affiché.
    test('les priorités ont un libellé affichable', () {
      expect(Priorite.basse.libelle, 'Basse');
      expect(Priorite.normale.libelle, 'Normale');
      expect(Priorite.haute.libelle, 'Haute');
    });
  });

  group('tacheDepuisJson', () {
    // Lecture d'un JSON minimal valide.
    test('un document valide sans échéance ni note', () {
      final tache = tacheDepuisJson({
        'id': 't1',
        'title': 'Installer Flutter',
        'priority': 'high',
        'done': true,
      });
      expect(tache.id, 't1');
      expect(tache.titre, 'Installer Flutter');
      expect(tache.priorite, Priorite.haute);
      expect(tache.faite, isTrue);
      expect(tache.echeance, const SansEcheance());
      expect(tache.note, isNull);
    });

    // Lecture d'un JSON complet ; les clés inconnues sont ignorées.
    test('un document valide avec échéance et note', () {
      final tache = tacheDepuisJson({
        'id': 't2',
        'title': 'Payer le loyer',
        'priority': 'low',
        'done': false,
        'due': '2026-12-01',
        'note': 'virement',
        'autre': 'clé ignorée',
      });
      expect(tache.priorite, Priorite.basse);
      expect(tache.faite, isFalse);
      expect(tache.echeance, EcheanceDate(DateTime(2026, 12, 1)));
      expect(tache.note, 'virement');
    });

    // Les clés facultatives peuvent valoir null.
    test('"due" et "note" à null sont acceptés', () {
      final tache = tacheDepuisJson({
        'id': 't3',
        'title': 'Lire',
        'priority': 'normal',
        'done': false,
        'due': null,
        'note': null,
      });
      expect(tache.echeance, const SansEcheance());
      expect(tache.note, isNull);
    });

    Map<String, Object?> valide() => {
      'id': 't1',
      'title': 'Lire',
      'priority': 'low',
      'done': false,
    };

    // Une clé obligatoire manquante lève une FormatException.
    test('FormatException : clé obligatoire absente', () {
      for (final cle in ['id', 'title', 'priority', 'done']) {
        final json = valide()..remove(cle);
        expect(
          () => tacheDepuisJson(json),
          throwsFormatException,
          reason: 'clé $cle absente',
        );
      }
    });

    // Une valeur du mauvais type lève une FormatException.
    test('FormatException : valeur du mauvais type', () {
      expect(
        () => tacheDepuisJson(valide()..['id'] = 1),
        throwsFormatException,
      );
      expect(
        () => tacheDepuisJson(valide()..['title'] = 42),
        throwsFormatException,
      );
      expect(
        () => tacheDepuisJson(valide()..['done'] = 'non'),
        throwsFormatException,
      );
      expect(
        () => tacheDepuisJson(valide()..['note'] = 3),
        throwsFormatException,
      );
    });

    // Un id ou un titre vide lève une FormatException.
    test('FormatException : chaîne vide', () {
      expect(
        () => tacheDepuisJson(valide()..['id'] = ''),
        throwsFormatException,
      );
      expect(
        () => tacheDepuisJson(valide()..['title'] = ''),
        throwsFormatException,
      );
    });

    // Une priorité inconnue lève une FormatException.
    test('FormatException : priorité inconnue', () {
      expect(
        () => tacheDepuisJson(valide()..['priority'] = 'urgent'),
        throwsFormatException,
      );
    });

    // Une date illisible ou impossible lève une FormatException.
    test('FormatException : "due" n\'est pas une date lisible', () {
      for (final due in ['demain', '2026-13-01', '2026-02-30', '01/12/2026']) {
        expect(
          () => tacheDepuisJson(valide()..['due'] = due),
          throwsFormatException,
          reason: 'due = $due',
        );
      }
    });
  });

  group('tacheVersJson', () {
    void allerRetour(Tache tache) {
      final relue = tacheDepuisJson(tacheVersJson(tache));
      expect(relue.id, tache.id);
      expect(relue.titre, tache.titre);
      expect(relue.priorite, tache.priorite);
      expect(relue.echeance, tache.echeance);
      expect(relue.note, tache.note);
      expect(relue.faite, tache.faite);
    }

    // Sans échéance ni note : les clés facultatives sont omises.
    test('sans échéance ni note : clés facultatives omises', () {
      const tache = Tache(id: 't1', titre: 'Lire', faite: true);
      expect(tacheVersJson(tache), {
        'id': 't1',
        'title': 'Lire',
        'priority': 'normal',
        'done': true,
      });
      allerRetour(tache);
    });

    // Avec échéance et note : date AAAA-MM-JJ avec zéros.
    test('avec échéance et note : date AAAA-MM-JJ', () {
      final tache = Tache(
        id: 't2',
        titre: 'Réviser',
        priorite: Priorite.haute,
        echeance: EcheanceDate(DateTime(2027, 1, 5)),
        note: 'chapitre 3, café',
      );
      expect(tacheVersJson(tache), {
        'id': 't2',
        'title': 'Réviser',
        'priority': 'high',
        'done': false,
        'due': '2027-01-05',
        'note': 'chapitre 3, café',
      });
      allerRetour(tache);
    });

    // Aller-retour avec seulement une échéance, puis seulement une note.
    test('aller-retour avec échéance seule, puis note seule', () {
      allerRetour(
        Tache(
          id: 't3',
          titre: 'A',
          priorite: Priorite.basse,
          echeance: EcheanceDate(DateTime(2026, 12, 31)),
        ),
      );
      allerRetour(const Tache(id: 't4', titre: 'B', note: 'n'));
    });

    // Le service ne connaît pas les échéances hebdomadaires.
    test('une échéance hebdomadaire lève une ArgumentError', () {
      expect(
        () => tacheVersJson(
          Tache(id: 't5', titre: 'C', echeance: EcheanceHebdo(1)),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Echeance', () {
    // Un jour hebdomadaire hors de 1..7 est refusé.
    test('une échéance hebdomadaire hors de 1..7 est refusée', () {
      expect(() => EcheanceHebdo(0), throwsArgumentError);
      expect(() => EcheanceHebdo(8), throwsArgumentError);
      expect(EcheanceHebdo(1).jour, 1);
      expect(EcheanceHebdo(7).jour, 7);
    });

    // Une échéance datée ignore l'heure.
    test("une échéance datée ne garde pas l'heure", () {
      expect(
        EcheanceDate(DateTime(2026, 12, 1, 15, 30)),
        EcheanceDate(DateTime(2026, 12, 1)),
      );
    });
  });

  group('libelleEcheance', () {
    // Libellé d'une tâche sans échéance.
    test('sans échéance', () {
      expect(libelleEcheance(const SansEcheance()), 'sans échéance');
    });

    // Libellé d'une date : jour/mois sans zéro.
    test('une date : jour/mois sans zéro initial', () {
      expect(
        libelleEcheance(EcheanceDate(DateTime(2026, 12, 1))),
        'pour le 1/12',
      );
      expect(
        libelleEcheance(EcheanceDate(DateTime(2027, 1, 5))),
        'pour le 5/1',
      );
    });

    // Libellé hebdomadaire : le jour en minuscules.
    test('hebdomadaire : le jour en minuscules', () {
      expect(libelleEcheance(EcheanceHebdo(1)), 'chaque lundi');
      expect(libelleEcheance(EcheanceHebdo(6)), 'chaque samedi');
      expect(libelleEcheance(EcheanceHebdo(7)), 'chaque dimanche');
    });
  });

  group('estEnRetard', () {
    final jourJ = DateTime(2026, 11, 20);
    final veille = EcheanceDate(DateTime(2026, 11, 19));

    // Échéance la veille et tâche non faite : en retard.
    test('la veille, non faite : en retard', () {
      final tache = Tache(id: 'a', titre: 'A', echeance: veille);
      expect(
        estEnRetard(tache, aujourdhui: DateTime(2026, 11, 20, 15)),
        isTrue,
      );
    });

    // Une tâche faite n'est jamais en retard.
    test('la veille, faite : pas en retard', () {
      final tache = Tache(id: 'a', titre: 'A', echeance: veille, faite: true);
      expect(
        estEnRetard(tache, aujourdhui: DateTime(2026, 11, 20, 15)),
        isFalse,
      );
    });

    // L'heure ne compte pas pour le retard.
    test('le jour même à une autre heure : pas en retard', () {
      final tache = Tache(
        id: 'a',
        titre: 'A',
        echeance: EcheanceDate(DateTime(2026, 11, 20, 8)),
      );
      expect(
        estEnRetard(tache, aujourdhui: DateTime(2026, 11, 20, 18)),
        isFalse,
      );
    });

    // Sans échéance : jamais en retard.
    test('sans échéance : jamais en retard', () {
      const tache = Tache(id: 'a', titre: 'A');
      expect(estEnRetard(tache, aujourdhui: jourJ), isFalse);
    });

    // Échéance hebdomadaire : jamais en retard.
    test('hebdomadaire : jamais en retard', () {
      final tache = Tache(id: 'a', titre: 'A', echeance: EcheanceHebdo(1));
      expect(estEnRetard(tache, aujourdhui: jourJ), isFalse);
      expect(estEnRetard(tache, aujourdhui: DateTime(2030, 1, 1)), isFalse);
    });
  });

  group('bilan', () {
    // Bilan d'une collection vide.
    test('une collection vide donne (faites: 0, total: 0)', () {
      expect(bilan(<Tache>[]), (faites: 0, total: 0));
    });

    // Bilan d'une collection non vide.
    test('compte les tâches faites et le total', () {
      const taches = [
        Tache(id: 'a', titre: 'A', faite: true),
        Tache(id: 'b', titre: 'B'),
        Tache(id: 'c', titre: 'C', faite: true),
      ];
      expect(bilan(taches), (faites: 2, total: 3));
    });
  });

  group('aFaire', () {
    const courses = Tache(id: '1', titre: 'Courses', priorite: Priorite.basse);
    const dentiste = Tache(id: '2', titre: 'Dentiste');
    const passeport = Tache(
      id: '3',
      titre: 'Passeport',
      priorite: Priorite.haute,
    );
    const installer = Tache(
      id: '4',
      titre: 'Installer',
      priorite: Priorite.haute,
      faite: true,
    );
    const banque = Tache(id: '5', titre: 'Banque');
    const taches = [courses, dentiste, passeport, installer, banque];

    // aFaire filtre et trie (exemple du sujet).
    test('garde les non faites, de la plus urgente, puis par titre', () {
      expect(aFaire(taches), [passeport, banque, dentiste, courses]);
    });

    // aFaire respecte la priorité minimale.
    test('auMoins filtre les priorités trop basses', () {
      expect(aFaire(taches, auMoins: Priorite.normale), [
        passeport,
        banque,
        dentiste,
      ]);
      expect(aFaire(taches, auMoins: Priorite.haute), [passeport]);
    });

    // À priorité égale, tri par titre.
    test('à priorité égale, l\'ordre est celui des titres', () {
      const b = Tache(id: 'x', titre: 'B');
      const a = Tache(id: 'y', titre: 'A');
      expect(aFaire([b, a]), [a, b]);
    });

    // aFaire ne modifie pas la collection reçue.
    test('la collection reçue reste intacte', () {
      final entree = List<Tache>.of(taches);
      final resultat = aFaire(entree);
      expect(entree, taches);
      expect(identical(resultat, entree), isFalse);
    });
  });

  group('Tache.copyWith (immuabilité)', () {
    const originale = Tache(
      id: 't1',
      titre: 'Lire',
      priorite: Priorite.basse,
      note: 'chapitre 3',
    );

    // copyWith crée une nouvelle tâche, l'originale ne change pas.
    test("une tâche modifiée est nouvelle, l'originale reste inchangée", () {
      final modifiee = originale.copyWith(
        faite: true,
        titre: 'Relire',
        priorite: Priorite.haute,
        echeance: EcheanceHebdo(2),
      );
      expect(modifiee.id, 't1');
      expect(modifiee.faite, isTrue);
      expect(modifiee.titre, 'Relire');
      expect(modifiee.priorite, Priorite.haute);
      expect(modifiee.echeance, EcheanceHebdo(2));
      expect(modifiee.note, 'chapitre 3');

      expect(originale.faite, isFalse);
      expect(originale.titre, 'Lire');
      expect(originale.priorite, Priorite.basse);
      expect(originale.echeance, const SansEcheance());
    });

    // copyWith peut retirer la note.
    test('on peut obtenir une tâche sans note', () {
      final sansNote = originale.copyWith(supprimerNote: true);
      expect(sansNote.note, isNull);
      expect(originale.note, 'chapitre 3');
    });

    // Valeurs par défaut d'une tâche.
    test('une tâche a des valeurs par défaut', () {
      const tache = Tache(id: 'a', titre: 'A');
      expect(tache.priorite, Priorite.normale);
      expect(tache.echeance, const SansEcheance());
      expect(tache.note, isNull);
      expect(tache.faite, isFalse);
    });
  });
}
