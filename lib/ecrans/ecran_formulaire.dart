import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../etat/taches_vm.dart';
import '../modele/taches.dart';
import '../theme/theme_carbon.dart';
import '../widgets/page_centree.dart';
import '../widgets/panneau.dart';

/// Création (POST) ou modification (PUT) d'une tâche. Le formulaire ne se
/// ferme qu'après la confirmation du service ; un échec le garde ouvert,
/// avec ses saisies, et affiche le message. Il se ferme en renvoyant vrai.
class EcranFormulaire extends StatefulWidget {
  const EcranFormulaire({super.key, this.tacheInitiale});

  final Tache? tacheInitiale;

  @override
  State<EcranFormulaire> createState() => _EcranFormulaireState();
}

class _EcranFormulaireState extends State<EcranFormulaire> {
  final _cleFormulaire = GlobalKey<FormState>();
  final _titre = TextEditingController();
  final _note = TextEditingController();
  Priorite _priorite = Priorite.normale;
  Echeance _echeance = const SansEcheance();
  String? _erreurEcheance;
  String? _erreurService;
  bool _enregistrement = false;

  @override
  void initState() {
    super.initState();
    final tache = widget.tacheInitiale;
    if (tache != null) {
      _titre.text = tache.titre;
      _note.text = tache.note ?? '';
      _priorite = tache.priorite;
      _echeance = tache.echeance;
    }
  }

  @override
  void dispose() {
    _titre.dispose();
    _note.dispose();
    super.dispose();
  }

  DateTime _aujourdhui() {
    final maintenant = DateTime.now();
    return DateTime(maintenant.year, maintenant.month, maintenant.day);
  }

  String? _validerTitre(String? valeur) {
    final titre = (valeur ?? '').trim();
    if (titre.isEmpty) {
      return 'Le titre est obligatoire';
    }
    if (titre.length > 60) {
      return 'Le titre fait 60 caractères au plus';
    }
    return null;
  }

  String? _validerNote(String? valeur) {
    if ((valeur ?? '').trim().length > 200) {
      return 'La note fait 200 caractères au plus';
    }
    return null;
  }

  String? _validerEcheance() {
    final echeance = _echeance;
    if (echeance is EcheanceDate && echeance.date.isBefore(_aujourdhui())) {
      return "L'échéance ne peut pas être antérieure à aujourd'hui";
    }
    return null;
  }

  Future<void> _choisirDate() async {
    final aujourdhui = _aujourdhui();
    final date = await showDatePicker(
      context: context,
      initialDate: aujourdhui,
      firstDate: aujourdhui,
      lastDate: DateTime(aujourdhui.year + 10),
    );
    if (!mounted || date == null) {
      return;
    }
    setState(() {
      _echeance = EcheanceDate(date);
      _erreurEcheance = null;
    });
  }

  Future<void> _enregistrer() async {
    final champsValides = _cleFormulaire.currentState!.validate();
    final erreurEcheance = _validerEcheance();
    setState(() {
      _erreurEcheance = erreurEcheance;
      _erreurService = null;
    });
    if (!champsValides || erreurEcheance != null) {
      return;
    }

    final initiale = widget.tacheInitiale;
    final note = _note.text.trim();
    final tache = Tache(
      // À la création, l'identifiant est attribué par le service.
      id: initiale?.id ?? '',
      titre: _titre.text.trim(),
      priorite: _priorite,
      echeance: _echeance,
      note: note.isEmpty ? null : note,
      faite: initiale?.faite ?? false,
    );

    final vm = context.read<TachesVM>();
    setState(() {
      _enregistrement = true;
    });
    final erreur = initiale == null
        ? await vm.ajouter(tache)
        : await vm.remplacer(tache);
    if (!mounted) {
      return;
    }
    if (erreur == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _enregistrement = false;
      _erreurService = erreur.message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final creation = widget.tacheInitiale == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(creation ? 'Nouvelle tâche' : 'Modifier la tâche'),
      ),
      body: PageCentree(
        largeurMax: 720,
        child: Panneau(
          padding: const EdgeInsets.all(Espacement.l),
          child: Form(
            key: _cleFormulaire,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _titre,
                  decoration: const InputDecoration(
                    labelText: 'Titre',
                    helperText: 'Obligatoire · 60 caractères au plus',
                  ),
                  validator: _validerTitre,
                ),
                const SizedBox(height: Espacement.m),
                const _Libelle('Priorité'),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SegmentedButton<Priorite>(
                    showSelectedIcon: false,
                    segments: [
                      for (final priorite in Priorite.values)
                        ButtonSegment(
                          value: priorite,
                          label: Text(priorite.libelle),
                        ),
                    ],
                    selected: {_priorite},
                    onSelectionChanged: (choix) {
                      setState(() {
                        _priorite = choix.first;
                      });
                    },
                  ),
                ),
                const SizedBox(height: Espacement.m),
                const _Libelle('Échéance'),
                _champEcheance(),
                const SizedBox(height: Espacement.m),
                TextFormField(
                  controller: _note,
                  decoration: const InputDecoration(
                    labelText: 'Note (facultative)',
                    helperText: '200 caractères au plus',
                    alignLabelWithHint: true,
                  ),
                  minLines: 3,
                  maxLines: 6,
                  validator: _validerNote,
                ),
                const SizedBox(height: Espacement.l),
                if (_erreurService != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Espacement.s),
                    child: Text(
                      _erreurService!,
                      style: const TextStyle(color: CouleursCarbon.rouge60),
                    ),
                  ),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: Espacement.xs,
                  runSpacing: Espacement.xs,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Annuler'),
                    ),
                    FilledButton(
                      onPressed: _enregistrement ? null : _enregistrer,
                      child: _enregistrement
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: CouleursCarbon.blanc,
                              ),
                            )
                          : const Text('Enregistrer'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _champEcheance() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: Espacement.s,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: CouleursCarbon.gris10,
            border: Border(
              bottom: BorderSide(
                color: _erreurEcheance == null
                    ? CouleursCarbon.gris50
                    : CouleursCarbon.rouge60,
              ),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.event, size: 20, color: CouleursCarbon.gris70),
              const SizedBox(width: Espacement.xs),
              Expanded(child: Text(libelleEcheance(_echeance))),
            ],
          ),
        ),
        if (_erreurEcheance != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              _erreurEcheance!,
              style: const TextStyle(
                color: CouleursCarbon.rouge60,
                fontSize: 12,
              ),
            ),
          ),
        Wrap(
          spacing: Espacement.xs,
          children: [
            TextButton(
              onPressed: _choisirDate,
              child: const Text('Choisir une date'),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _echeance = const SansEcheance();
                  _erreurEcheance = null;
                });
              },
              child: const Text('Aucune'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Libelle extends StatelessWidget {
  const _Libelle(this.texte);

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Espacement.xs),
      child: Text(
        texte,
        style: const TextStyle(fontSize: 12, color: CouleursCarbon.gris70),
      ),
    );
  }
}
