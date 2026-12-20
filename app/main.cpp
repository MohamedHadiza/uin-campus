#include "uincampus/uincampus.hpp"

#include <algorithm>
#include <cstdlib>
#include <format>
#include <iostream>
#include <memory>
#include <print>
#include <string>
#include <utility>
#include <vector>

namespace {

[[nodiscard]] std::shared_ptr<const uin::ModeEvaluation> saisirModeEvaluation()
{
    const int choix =
        uin::lireEntier("  Mode d'évaluation (1 = Examen seul, 2 = CC + Examen) : ", 1, 2);
    if (choix == 2) {
        while (true) {
            const double noteCC =
                uin::lireNote("  Poids CC (strictement entre 0 et 20) : ").valeur();
            if (noteCC > 0.0 && noteCC < 20.0) {
                return std::make_shared<const uin::ControleContinuEtExamen>(noteCC / 20.0);
            }
            std::println(
                "Le poids du contrôle continu doit être strictement compris entre 0 et 20.");
        }
    }
    return std::make_shared<const uin::ExamenSeul>();
}

[[nodiscard]] uin::Matricule saisirMatricule(const std::vector<uin::Etudiant>& etudiants)
{
    while (true) {
        try {
            uin::Matricule matricule{uin::lireTexteNonVide("  Matricule (ex. UIN-2026-001) : ")};
            if (std::ranges::any_of(etudiants, [&matricule](const uin::Etudiant& etudiant) {
                    return etudiant.matricule() == matricule.texte();
                })) {
                std::println("Le matricule {} est déjà inscrit.", matricule);
                continue;
            }
            return matricule;
        } catch (const std::invalid_argument& e) {
            std::println("{}", e.what());
        }
    }
}

[[nodiscard]] uin::UE saisirUE(int numero)
{
    std::println("\nUE {}", numero);
    std::string code = uin::lireTexteNonVide("  Code : ");
    std::string intitule = uin::lireTexteNonVide("  Intitulé : ");
    const int credits = uin::lireEntier("  Crédits (1 à 30) : ", 1, 30);
    const int coefficient =
        uin::lireEntier("  Coefficient (1 à 10, 0 = égal aux crédits) : ", 0, 10);
    auto evaluation = saisirModeEvaluation();
    return uin::UE{std::move(code), std::move(intitule), credits,
                   static_cast<double>(coefficient == 0 ? credits : coefficient),
                   std::move(evaluation)};
}

[[nodiscard]] uin::Note saisirNoteFinale(const uin::UE& ue)
{
    const uin::ModeEvaluation& evaluation = ue.evaluation();
    std::vector<uin::Note> epreuves;
    epreuves.reserve(evaluation.nombreEpreuves());
    for (std::size_t k{0}; k < evaluation.nombreEpreuves(); ++k) {
        epreuves.emplace_back(
            uin::lireNote(std::format("    {} {} : ", ue.code(), evaluation.libelleEpreuve(k))));
    }
    return ue.noteFinale(epreuves);
}

void afficherReleve(const uin::Etudiant& etudiant)
{
    std::println("\n--- Relevé de {} {} ({}) ---", etudiant.prenom(), etudiant.nom(),
                 etudiant.matricule());
    if (!etudiant.aDesResultats()) {
        std::println("Aucun résultat enregistré.");
        return;
    }
    for (const auto& [ue, note] : etudiant.resultats()) {
        std::println("  {:<8} {:<30} coeff {:>4.1f}  crédits {:>2}  note {:>6.2f}  {}", ue->code(),
                     ue->intitule(), ue->coefficient(), ue->credits(), note,
                     note.estValidante() ? "Validée" : "Non validée");
    }
    const auto& meilleur = etudiant.meilleurResultat();
    std::println("Moyenne : {:.2f} | Mention : {} | Crédits obtenus : {} / {}", etudiant.moyenne(),
                 etudiant.mention(), etudiant.creditsObtenus(), etudiant.creditsInscrits());
    std::println("Meilleur résultat : {} ({:.2f})", meilleur.ue->code(), meilleur.note);
}

int executerApplication()
{
    std::println("UIN-Campus – Gestion des erreurs (Chapitre 15)");

    uin::Semestre semestre{uin::lireTexteNonVide("\nSemestre (ex. B2 Informatique S3) : ")};
    const int nbUE = uin::lireEntier("Nombre d'UE (1 à 30) : ", 1, 30);

    for (int i{1}; i <= nbUE; ++i) {
        try {
            semestre.ajouterUE(saisirUE(i));
        } catch (const uin::ConflitDonnees& e) {
            std::println(std::cerr, "{} — UE ignorée", e.what());
        } catch (const std::invalid_argument& e) {
            std::println(std::cerr, "{} — UE ignorée", e.what());
        }
    }

    std::println("\nProgramme {} ({} crédits)", semestre.libelle(), semestre.totalCredits());
    for (const auto& ue : semestre.ues()) {
        std::println("  {:<8} {:<30} {:>2} cr.  {}", ue->code(), ue->intitule(), ue->credits(),
                     ue->evaluation().description());
    }

    const int nbEtudiants = uin::lireEntier("\nNombre d'étudiants (1 à 100) : ", 1, 100);
    std::vector<uin::Etudiant> etudiants;
    etudiants.reserve(static_cast<std::size_t>(nbEtudiants));

    for (int i{1}; i <= nbEtudiants; ++i) {
        std::println("\nÉtudiant {}", i);
        uin::Matricule matricule = saisirMatricule(etudiants);
        std::string nom = uin::lireTexteNonVide("  Nom : ");
        std::string prenom = uin::lireTexteNonVide("  Prénom : ");

        uin::Etudiant etudiant{std::move(matricule), std::move(nom), std::move(prenom)};

        for (const auto& ue : semestre.ues()) {
            etudiant.enregistrerResultat(ue, saisirNoteFinale(*ue));
        }
        afficherReleve(etudiant);
        etudiants.push_back(std::move(etudiant));
    }

    std::println("\n--- Observation du partage des UE ---");
    for (const auto& ue : semestre.ues()) {
        std::println("UE {} partagée par {} propriétaire(s)", ue->code(), ue.use_count());
    }

    return EXIT_SUCCESS;
}

} // namespace

int main()
{
    try {
        return executerApplication();
    } catch (const uin::SaisieInterrompue& e) {
        std::println(std::cerr, "\n{}", e.what());
        return 2;
    } catch (const uin::ErreurUIN& e) {
        std::println(std::cerr, "Erreur : {}", e.what());
        return EXIT_FAILURE;
    } catch (const std::exception& e) {
        std::println(std::cerr, "Erreur inattendue : {}", e.what());
        return EXIT_FAILURE;
    }
}
