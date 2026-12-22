import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mes_taches/donnees/erreurs_taches.dart';
import 'package:mes_taches/donnees/service_taches.dart';
import 'package:mes_taches/modele/taches.dart';

/// Une réponse JSON encodée en UTF-8 (annexe, § 7.1).
http.Response reponseJson(Object? corps, [int statut = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(corps)),
      statut,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ServiceTaches serviceAvec(
  MockClientHandler repondre, {
  String adresse = 'http://localhost:8080/',
}) => ServiceTaches(
  client: MockClient(repondre),
  adresse: Uri.parse(adresse),
  delai: const Duration(milliseconds: 50),
);

Matcher leve<T extends ErreurTaches>() => throwsA(isA<T>());

void main() {
  group('lister', () {
    test('GET /taches donne les tâches typées, accents compris', () async {
      late http.Request recue;
      final service = serviceAvec((requete) async {
        recue = requete;
        return reponseJson([
          {'id': 't1', 'title': 'Réviser', 'priority': 'low', 'done': false},
          {
            'id': 't2',
            'title': 'Payer',
            'priority': 'high',
            'done': true,
            'due': '2027-01-15',
            'note': 'café',
          },
        ]);
      });

      final taches = await service.lister();

      expect(recue.method, 'GET');
      expect(recue.url.toString(), 'http://localhost:8080/taches');
      expect(taches, hasLength(2));
      expect(taches[0].titre, 'Réviser');
      expect(taches[0].priorite, Priorite.basse);
      expect(taches[1].echeance, EcheanceDate(DateTime(2027, 1, 15)));
      expect(taches[1].note, 'café');
      expect(taches[1].faite, isTrue);
    });

    test('un tableau vide donne une liste vide', () async {
      final service = serviceAvec((_) async => reponseJson([]));
      expect(await service.lister(), isEmpty);
    });

    test('l\'adresse sans « / » final est complétée', () async {
      late Uri url;
      final service = serviceAvec((requete) async {
        url = requete.url;
        return reponseJson([]);
      }, adresse: 'http://localhost:8081');

      await service.lister();
      expect(url.toString(), 'http://localhost:8081/taches');
    });
  });

  group('échecs typés', () {
    test('404 : Refus, avec le message du service', () async {
      final service = serviceAvec(
        (_) async => reponseJson({'erreur': 'tâche introuvable : t9'}, 404),
      );
      await expectLater(
        service.remplacer(const Tache(id: 't9', titre: 'X')),
        throwsA(
          isA<Refus>()
              .having((e) => e.statut, 'statut', 404)
              .having(
                (e) => e.messageService,
                'messageService',
                'tâche introuvable : t9',
              ),
        ),
      );
    });

    test('400 : Refus, avec le message du service', () async {
      final service = serviceAvec(
        (_) async =>
            reponseJson({'erreur': '« title » : ne doit pas être vide'}, 400),
      );
      await expectLater(
        service.creer(const Tache(id: '', titre: ' ')),
        throwsA(
          isA<Refus>()
              .having((e) => e.statut, 'statut', 400)
              .having(
                (e) => e.messageService,
                'messageService',
                '« title » : ne doit pas être vide',
              ),
        ),
      );
    });

    test('500 : PanneService, avec le message du service', () async {
      final service = serviceAvec(
        (_) async => reponseJson({'erreur': 'panne simulée du serveur'}, 500),
      );
      await expectLater(
        service.lister(),
        throwsA(
          isA<PanneService>()
              .having((e) => e.statut, 'statut', 500)
              .having((e) => e.detail, 'detail', contains('panne simulée')),
        ),
      );
    });

    test('JSON tronqué : ReponseIllisible', () async {
      final service = serviceAvec(
        (_) async => http.Response.bytes(
          utf8.encode('[{"id": "t1", "title": "Installer'),
          200,
        ),
      );
      await expectLater(service.lister(), leve<ReponseIllisible>());
    });

    test('JSON hors contrat (scénario inattendu) : ReponseIllisible', () async {
      final service = serviceAvec(
        (_) async => reponseJson([
          {
            'id': 't1',
            'title': 'Installer Flutter',
            'priority': 'urgent',
            'done': true,
          },
          {'id': 't2', 'priority': 'normal', 'done': false},
          {
            'id': 't3',
            'title': 'Faire les courses',
            'priority': 'low',
            'done': 'non',
          },
        ]),
      );
      await expectLater(service.lister(), leve<ReponseIllisible>());
    });

    test('un objet au lieu d\'un tableau : ReponseIllisible', () async {
      final service = serviceAvec((_) async => reponseJson({'id': 't1'}));
      await expectLater(service.lister(), leve<ReponseIllisible>());
    });

    test('ClientException (service arrêté) : EchecTransport', () async {
      final service = serviceAvec(
        (_) async => throw http.ClientException('connexion refusée'),
      );
      await expectLater(service.lister(), leve<EchecTransport>());
    });

    test('aucune réponse avant le délai : EchecTransport', () async {
      final service = serviceAvec((_) => Completer<http.Response>().future);
      await expectLater(
        service.lister(),
        throwsA(
          isA<EchecTransport>().having(
            (e) => e.delaiDepasse,
            'delaiDepasse',
            isTrue,
          ),
        ),
      );
    });
  });

  group('écritures', () {
    test('POST /taches : corps sans id, tâche du service (201)', () async {
      late http.Request recue;
      final service = serviceAvec((requete) async {
        recue = requete;
        return reponseJson({
          'id': 't7',
          'title': 'Réviser le CM 02',
          'priority': 'high',
          'done': false,
          'due': '2027-01-10',
        }, 201);
      });

      final creee = await service.creer(
        Tache(
          id: '',
          titre: 'Réviser le CM 02',
          priorite: Priorite.haute,
          echeance: EcheanceDate(DateTime(2027, 1, 10)),
        ),
      );

      expect(recue.method, 'POST');
      expect(recue.url.toString(), 'http://localhost:8080/taches');
      expect(recue.headers['content-type'], contains('application/json'));
      expect(jsonDecode(utf8.decode(recue.bodyBytes)), {
        'title': 'Réviser le CM 02',
        'priority': 'high',
        'done': false,
        'due': '2027-01-10',
      });
      expect(creee.id, 't7');
      expect(creee.titre, 'Réviser le CM 02');
    });

    test('POST répondu 200 au lieu de 201 : ReponseIllisible', () async {
      final service = serviceAvec(
        (_) async => reponseJson({
          'id': 't1',
          'title': 'A',
          'priority': 'low',
          'done': false,
        }),
      );
      await expectLater(
        service.creer(const Tache(id: '', titre: 'A')),
        leve<ReponseIllisible>(),
      );
    });

    test('PUT /taches/{id} : la tâche complète, tâche enregistrée', () async {
      late http.Request recue;
      final service = serviceAvec((requete) async {
        recue = requete;
        return reponseJson(jsonDecode(requete.body));
      });

      final enregistree = await service.remplacer(
        const Tache(id: 't2', titre: 'Relire le CM 01', faite: true),
      );

      expect(recue.method, 'PUT');
      expect(recue.url.path, '/taches/t2');
      expect(jsonDecode(recue.body), {
        'id': 't2',
        'title': 'Relire le CM 01',
        'priority': 'normal',
        'done': true,
      });
      expect(enregistree.faite, isTrue);
    });

    test('DELETE /taches/{id} : 204 sans corps', () async {
      late http.Request recue;
      final service = serviceAvec((requete) async {
        recue = requete;
        return http.Response('', 204);
      });

      await service.supprimer('t3');

      expect(recue.method, 'DELETE');
      expect(recue.url.path, '/taches/t3');
    });

    test('DELETE répondu 200 (scénario invalide) : ReponseIllisible', () async {
      final service = serviceAvec(
        (_) async => http.Response('[{"id": "t1", "title": "Installer', 200),
      );
      await expectLater(service.supprimer('t3'), leve<ReponseIllisible>());
    });
  });
}
