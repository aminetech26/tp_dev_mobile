import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../donnees/exemples.dart';
import '../modele/taches.dart';
import '../theme/theme_carbon.dart';
import '../widgets/contenu_centre.dart';
import '../widgets/statistique.dart';
import '../widgets/tuile_tache.dart';
import 'ecran_detail.dart';
import 'ecran_formulaire.dart';

enum Filtre {
  toutes('Toutes', 'Aucune tâche'),
  aFaire('À faire', 'Aucune tâche à faire'),
  faites('Faites', 'Aucune tâche faite');

  const Filtre(this.libelle, this.messageVide);

  final String libelle;
  final String messageVide;
}

class EcranListe extends StatefulWidget {
  const EcranListe({super.key});

  @override
  State<EcranListe> createState() => _EcranListeState();
}

class _EcranListeState extends State<EcranListe> {
  final List<Tache> _taches = [];
  Filtre _filtre = Filtre.toutes;
  int _prochainNumero = 1;

  @override
  void initState() {
    super.initState();
    final documents = jsonDecode(tachesExempleJson) as List<dynamic>;
    for (final document in documents) {
      _taches.add(tacheDepuisJson(document as Map<String, Object?>));
    }
    _prochainNumero = _taches.length + 1;
  }

  String _nouvelIdentifiant() {
    var id = 't$_prochainNumero';
    _prochainNumero++;
    while (_taches.any((tache) => tache.id == id)) {
      id = 't$_prochainNumero';
      _prochainNumero++;
    }
    return id;
  }

  void _remplacer(Tache nouvelle) {
    setState(() {
      final index = _taches.indexWhere((tache) => tache.id == nouvelle.id);
      if (index != -1) {
        _taches[index] = nouvelle;
      }
    });
  }

  void _cocher(Tache tache) {
    _remplacer(tache.copyWith(faite: !tache.faite));
  }

  Future<void> _ouvrirDetail(Tache tache) async {
    final resultat = await Navigator.push<Tache>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EcranDetail(tache: tache, aujourdhui: DateTime.now()),
      ),
    );
    if (!mounted || resultat == null) {
      return;
    }
    _remplacer(resultat);
  }

  Future<void> _ouvrirFormulaire() async {
    final id = _nouvelIdentifiant();
    final nouvelle = await Navigator.push<Tache>(
      context,
      MaterialPageRoute(builder: (context) => EcranFormulaire(id: id)),
    );
    if (!mounted || nouvelle == null) {
      return;
    }
    setState(() {
      _taches.add(nouvelle);
    });
  }

  void _supprimer(Tache tache) {
    final index = _taches.indexWhere((t) => t.id == tache.id);
    setState(() {
      _taches.removeAt(index);
    });
    final messager = ScaffoldMessenger.of(context);
    messager.hideCurrentSnackBar();
    messager.showSnackBar(
      SnackBar(
        content: Text('« ${tache.titre} » supprimée'),
        action: SnackBarAction(
          label: 'Annuler',
          onPressed: () {
            if (!mounted) {
              return;
            }
            setState(() {
              _taches.insert(index.clamp(0, _taches.length), tache);
            });
          },
        ),
      ),
    );
  }

  List<Tache> _tachesVisibles() {
    return switch (_filtre) {
      Filtre.toutes => _taches,
      Filtre.aFaire => aFaire(_taches),
      Filtre.faites => _taches.where((tache) => tache.faite).toList(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final resume = bilan(_taches);
    final nombreAFaire = resume.total - resume.faites;
    final visibles = _tachesVisibles();
    final aujourdhui = DateTime.now();
    final nombreEnRetard = _taches
        .where((tache) => estEnRetard(tache, aujourdhui: aujourdhui))
        .length;

    return Scaffold(
      appBar: AppBar(title: const Text('Mes tâches')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ouvrirFormulaire,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: ContenuCentre(
        largeurMax: 960,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Espacement.s,
                Espacement.m,
                Espacement.s,
                0,
              ),
              child: _enTete(context, resume, nombreAFaire, nombreEnRetard),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Espacement.s,
                Espacement.m,
                Espacement.s,
                Espacement.xs,
              ),
              child: Center(
                child: SegmentedButton<Filtre>(
                  showSelectedIcon: false,
                  segments: [
                    for (final filtre in Filtre.values)
                      ButtonSegment(value: filtre, label: Text(filtre.libelle)),
                  ],
                  selected: {_filtre},
                  onSelectionChanged: (choix) {
                    setState(() {
                      _filtre = choix.first;
                    });
                  },
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Espacement.s,
                  0,
                  Espacement.s,
                  Espacement.m,
                ),
                child: Material(
                  color: CouleursCarbon.blanc,
                  shape: Border.all(color: CouleursCarbon.gris20),
                  clipBehavior: Clip.hardEdge,
                  child: visibles.isEmpty
                      ? _listeVide()
                      : _liste(visibles, aujourdhui),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _enTete(
    BuildContext context,
    ({int faites, int total}) resume,
    int nombreAFaire,
    int nombreEnRetard,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          '$nombreAFaire à faire',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w300),
        ),
        const SizedBox(height: 4),
        const Text(
          'Touchez une tâche pour son détail, glissez-la vers la gauche '
          'pour la supprimer.',
          textAlign: TextAlign.center,
          style: TextStyle(color: CouleursCarbon.gris70),
        ),
        const SizedBox(height: Espacement.s),
        Row(
          children: [
            Expanded(
              child: Statistique(
                libelle: 'Au total',
                valeur: resume.total,
                couleur: CouleursCarbon.bleu60,
              ),
            ),
            const SizedBox(width: Espacement.xs),
            Expanded(
              child: Statistique(
                libelle: 'Terminées',
                valeur: resume.faites,
                couleur: CouleursCarbon.vert60,
              ),
            ),
            const SizedBox(width: Espacement.xs),
            Expanded(
              child: Statistique(
                libelle: 'En retard',
                valeur: nombreEnRetard,
                couleur: CouleursCarbon.rouge60,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _listeVide() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.inbox_outlined,
            size: 48,
            color: CouleursCarbon.gris50,
          ),
          const SizedBox(height: Espacement.xs),
          Text(
            _filtre.messageVide,
            style: const TextStyle(color: CouleursCarbon.gris70),
          ),
        ],
      ),
    );
  }

  Widget _liste(List<Tache> visibles, DateTime aujourdhui) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: visibles.length,
      separatorBuilder: (context, index) => const Divider(),
      itemBuilder: (context, index) {
        final tache = visibles[index];
        return Dismissible(
          key: ValueKey(tache.id),
          direction: DismissDirection.endToStart,
          background: Container(
            color: CouleursCarbon.rouge60,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: Espacement.s),
            child: const Icon(Icons.delete, color: CouleursCarbon.blanc),
          ),
          onDismissed: (_) => _supprimer(tache),
          child: TuileTache(
            tache: tache,
            aujourdhui: aujourdhui,
            onCocher: () => _cocher(tache),
            onOuvrir: () => _ouvrirDetail(tache),
          ),
        );
      },
    );
  }
}
