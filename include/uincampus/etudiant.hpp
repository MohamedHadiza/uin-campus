#include <memory>
#pragma once

#include "uincampus/note.hpp"
#include "uincampus/personne.hpp"
#include "uincampus/regles.hpp"
#include "uincampus/ue.hpp"

#include "uincampus/matricule.hpp"
#include <initializer_list>

#include <string>
#include <vector>

namespace uin {

/// Identité d'un étudiant (agrégat : à initialiser avec des initialiseurs désignés).
struct Identite {
    Matricule matricule;
    std::string nom;
    std::string prenom;
};

/// Note obtenue par un étudiant dans une UE.
struct ResultatUE {
    std::shared_ptr<const UE> ue;
    Note note;
};

/// Étudiant inscrit à l'UIN.
/// Invariants : ceux de Personne ; matricule non vide ; au plus un résultat par code d'UE.
class Etudiant : public Personne {
  public:
    Etudiant(Matricule matricule, std::string nom, std::string prenom);
    /// @throws std::invalid_argument si le matricule, le nom ou le prénom est vide
    explicit Etudiant(Identite identite);

    /// Étudiant et ses premiers résultats (un résultat en double remplace le précédent).
    /// @throws std::invalid_argument si l'identité est invalide
    Etudiant(Identite identite, std::initializer_list<ResultatUE> resultats);

    [[nodiscard]] const std::string& matricule() const noexcept { return matricule_; }
    [[nodiscard]] std::string_view statut() const override { return "Étudiant"; }
    // nom(), prenom(), nomComplet() : hérités de Personne

    /// Enregistre la note obtenue dans une UE.
    /// Si l'UE figure déjà dans les résultats, sa note est remplacée.
    /// Enregistre la note obtenue dans une UE (remplace la note si l'UE est déjà présente).
    /// Enregistre la note obtenue dans une UE (remplace la note si l'UE est déjà présente).
    /// L'étudiant partage l'UE (paramètre puits).
    /// @throws std::invalid_argument si ue est nul
    void enregistrerResultat(std::shared_ptr<const UE> ue, Note note);

    [[nodiscard]] const std::vector<ResultatUE>& resultats() const { return resultats_; }
    [[nodiscard]] bool aDesResultats() const { return !resultats_.empty(); }
    /// Résultat dont la note est la plus haute (le premier en cas d'égalité).
    /// @pre aDesResultats()
    [[nodiscard]] const ResultatUE& meilleurResultat() const;

    /// Moyenne pondérée par les coefficients des UE.
    /// @pre aDesResultats()
    [[nodiscard]] double moyenne() const;

    /// Somme des crédits des UE validées.
    [[nodiscard]] int creditsObtenus() const;

    /// Somme des crédits de toutes les UE présentes dans les résultats.
    [[nodiscard]] int creditsInscrits() const;

    /// @pre aDesResultats()
    [[nodiscard]] Mention mention() const;

  private:
    std::string matricule_;
    std::vector<ResultatUE> resultats_;
};

} // namespace uin
