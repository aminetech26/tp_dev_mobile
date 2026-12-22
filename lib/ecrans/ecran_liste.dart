import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../donnees/erreurs_taches.dart';
import '../etat/taches_vm.dart';
import '../modele/taches.dart';
import '../theme/theme_carbon.dart';
import '../widgets/contenu_centre.dart';
import '../widgets/statistique.dart';
import '../widgets/tuile_tache.dart';
import 'ecran_detail.dart';
import 'ecran_formulaire.dart';
import 'messages.dart';

class EcranListe extends StatelessWidget {
  const EcranListe({super.key});

  Future<void> _cocher(BuildContext context, Tache tache) async {
    final messager = ScaffoldMessenger.of(context);
    final erreur = await context.read<TachesVM>().cocher(tache);
    if (erreur != null) {
      afficherErreur(messager, erreur);
    }
  }

  void _ouvrirDetail(BuildContext context, Tache tache) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            EcranDetail(id: tache.id, aujourdhui: DateTime.now()),
      ),
    );
  }

  void _ouvrirFormulaire(BuildContext context) {
    Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const EcranFormulaire()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TachesVM>();
    final etat = vm.etat;
    final listeAffichee = etat is EtatVide || etat is EtatDonnees;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes tâches'),
        actions: [
          IconButton(
            tooltip: vm.cocheOptimiste
                ? 'Coche optimiste (E2) : activée'
                : 'Coche optimiste (E2) : désactivée',
            isSelected: vm.cocheOptimiste,
            icon: const Icon(Icons.flash_off),
            selectedIcon: const Icon(Icons.flash_on),
            onPressed: () => context.read<TachesVM>().choisirCocheOptimiste(
              !vm.cocheOptimiste,
            ),
          ),
          IconButton(
            tooltip: 'Rafraîchir',
            icon: const Icon(Icons.refresh),
            onPressed: etat is EtatChargement
                ? null
                : () => context.read<TachesVM>().charger(),
          ),
        ],
      ),
      floatingActionButton: listeAffichee
          ? FloatingActionButton.extended(
              onPressed: () => _ouvrirFormulaire(context),
              icon: const Icon(Icons.add),
              label: const Text('Ajouter'),
            )
          : null,
      body: switch (etat) {
        EtatChargement(:final reessai) => _VueChargement(reessai: reessai),
        EtatErreur(:final erreur) => _VueErreur(erreur: erreur),
        EtatVide() => const _VueMessage(
          icone: Icons.inbox_outlined,
          texte: 'Aucune tâche',
          aide: 'Ajoutez votre première tâche avec « Ajouter ».',
        ),
        EtatDonnees() => _donnees(context, vm),
      },
    );
  }

  Widget _donnees(BuildContext context, TachesVM vm) {
    final aujourdhui = DateTime.now();
    final resume = vm.resume;
    final visibles = vm.visibles;

    return ContenuCentre(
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
            child: _enTete(
              context,
              resume,
              resume.total - resume.faites,
              vm.nombreEnRetard(aujourdhui),
            ),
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
                selected: {vm.filtre},
                onSelectionChanged: (choix) =>
                    context.read<TachesVM>().choisirFiltre(choix.first),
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
                    ? _VueMessage(
                        icone: Icons.inbox_outlined,
                        texte: vm.filtre.messageVide,
                      )
                    : _liste(context, vm, visibles, aujourdhui),
              ),
            ),
          ),
        ],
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

  Widget _liste(
    BuildContext context,
    TachesVM vm,
    List<Tache> visibles,
    DateTime aujourdhui,
  ) {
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
          // La tâche ne quitte la liste qu'après la confirmation (204).
          confirmDismiss: (_) => supprimerTache(context, tache),
          child: TuileTache(
            tache: tache,
            aujourdhui: aujourdhui,
            enCours: vm.enCours(tache.id),
            onCocher: () => _cocher(context, tache),
            onOuvrir: () => _ouvrirDetail(context, tache),
          ),
        );
      },
    );
  }
}

class _VueChargement extends StatelessWidget {
  const _VueChargement({this.reessai});

  /// Non nul pendant un réessai automatique (E1).
  final Reessai? reessai;

  @override
  Widget build(BuildContext context) {
    final reessai = this.reessai;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Espacement.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: Espacement.s),
            if (reessai == null)
              const Text(
                'Chargement des tâches…',
                style: TextStyle(color: CouleursCarbon.gris70),
              )
            else ...[
              Text(
                'Nouvel essai ${reessai.numero}/${reessai.max}…',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 4),
              Text(
                reessai.cause.message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: CouleursCarbon.gris70),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VueErreur extends StatelessWidget {
  const _VueErreur({required this.erreur});

  final ErreurTaches erreur;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Espacement.m),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off,
              size: 48,
              color: CouleursCarbon.rouge60,
            ),
            const SizedBox(height: Espacement.xs),
            Text(erreur.message, textAlign: TextAlign.center),
            const SizedBox(height: Espacement.s),
            FilledButton.icon(
              onPressed: () => context.read<TachesVM>().charger(),
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VueMessage extends StatelessWidget {
  const _VueMessage({required this.icone, required this.texte, this.aide});

  final IconData icone;
  final String texte;
  final String? aide;

  @override
  Widget build(BuildContext context) {
    final aide = this.aide;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 48, color: CouleursCarbon.gris50),
          const SizedBox(height: Espacement.xs),
          Text(texte, style: const TextStyle(color: CouleursCarbon.gris70)),
          if (aide != null) ...[
            const SizedBox(height: 4),
            Text(
              aide,
              textAlign: TextAlign.center,
              style: const TextStyle(color: CouleursCarbon.gris50),
            ),
          ],
        ],
      ),
    );
  }
}
