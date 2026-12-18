#!/usr/bin/env bash
set -e

RACINE="${1:-.}"
cd "$RACINE"

if [ ! -f src/CMakeLists.txt ] || [ ! -f include/uincampus/etudiant.hpp ] || [ ! -f src/etudiant.cpp ] || [ ! -f include/uincampus/promotion.hpp ] || [ ! -f src/promotion.cpp ]; then
    echo "Ce dossier ne semble pas être le projet UIN-Campus attendu après le chapitre 9."
    exit 1
fi

if [ -f include/uincampus/matricule.hpp ]; then
    echo "Le chapitre 10 semble déjà ajouté (include/uincampus/matricule.hpp existe déjà) : rien n'a été modifié."
    exit 1
fi

# 1. Classe Matricule et Matricule::Generateur
cat > include/uincampus/matricule.hpp <<'INNER_EOF'
#pragma once

#include <string>
#include <string_view>

namespace uin {

class Matricule {
public:
    class Generateur;

    static constexpr std::string_view prefixe = "UIN";
    static constexpr int numeroMax = 999;

    explicit Matricule(std::string texte);

    [[nodiscard]] static bool estValide(std::string_view texte);

    [[nodiscard]] const std::string& texte() const { return texte_; }
    [[nodiscard]] int annee() const;
    [[nodiscard]] int numero() const;

private:
    std::string texte_;
};

class Matricule::Generateur {
public:
    explicit Generateur(int annee, int dernierNumero = 0);

    [[nodiscard]] Matricule suivant();

    [[nodiscard]] int annee() const { return annee_; }
    [[nodiscard]] int dernierNumero() const { return dernierNumero_; }

private:
    int annee_;
    int dernierNumero_;
};

} // namespace uin
INNER_EOF

cat > src/matricule.cpp <<'INNER_EOF'
#include "uincampus/matricule.hpp"

#include <cstddef>
#include <format>
#include <stdexcept>
#include <utility>

namespace uin {

namespace {

int versEntier(std::string_view chiffres)
{
    int valeur{0};
    for (char c : chiffres) {
        valeur = valeur * 10 + (c - '0');
    }
    return valeur;
}

constexpr bool estChiffre(char c)
{
    return c >= '0' && c <= '9';
}

} // namespace

bool Matricule::estValide(std::string_view texte)
{
    if (texte.size() != prefixe.size() + 9 || !texte.starts_with(prefixe)) {
        return false;
    }
    const std::string_view suite = texte.substr(prefixe.size());
    if (suite[0] != '-' || suite[5] != '-') {
        return false;
    }
    for (std::size_t i{1}; i < suite.size(); ++i) {
        if (i != 5 && !estChiffre(suite[i])) {
            return false;
        }
    }
    return versEntier(suite.substr(6, 3)) >= 1;
}

Matricule::Matricule(std::string texte) : texte_{std::move(texte)}
{
    if (!estValide(texte_)) {
        throw std::invalid_argument(
            std::format("Matricule invalide : « {} » (format attendu {}-AAAA-NNN)",
                        texte_, prefixe));
    }
}

int Matricule::annee() const
{
    return versEntier(std::string_view{texte_}.substr(prefixe.size() + 1, 4));
}

int Matricule::numero() const
{
    return versEntier(std::string_view{texte_}.substr(prefixe.size() + 6, 3));
}

Matricule::Generateur::Generateur(int annee, int dernierNumero)
    : annee_{annee}, dernierNumero_{dernierNumero}
{
    if (annee_ < 1000 || annee_ > 9999) {
        throw std::invalid_argument(std::format("Générateur : année invalide ({})", annee_));
    }
    if (dernierNumero_ < 0 || dernierNumero_ > numeroMax) {
        throw std::invalid_argument(
            std::format("Générateur : dernier numéro invalide ({})", dernierNumero_));
    }
}

Matricule Matricule::Generateur::suivant()
{
    if (dernierNumero_ >= numeroMax) {
        throw std::length_error(
            std::format("Plus aucun numéro de matricule disponible pour {}", annee_));
    }
    ++dernierNumero_;
    return Matricule{std::format("{}-{:04}-{:03}", prefixe, annee_, dernierNumero_)};
}

} // namespace uin
INNER_EOF

# 2. Mise à jour de Etudiant
python3 - <<'PYEOF'
import sys

def lire(chemin):
    with open(chemin, encoding="utf-8") as f:
        return f.read()

def ecrire(chemin, texte):
    with open(chemin, "w", encoding="utf-8") as f:
        f.write(texte)

def remplacer_une_fois(texte, ancien, nouveau, nom):
    if texte.count(ancien) != 1:
        print(f"ERREUR : repère introuvable ou ambigu dans {nom}.")
        sys.exit(1)
    return texte.replace(ancien, nouveau)

chemin_hpp = "include/uincampus/etudiant.hpp"
t_hpp = lire(chemin_hpp)
if '#include "uincampus/matricule.hpp"' not in t_hpp:
    t_hpp = remplacer_une_fois(t_hpp, "#include <string>", '#include "uincampus/matricule.hpp"\n\n#include <string>', chemin_hpp)
t_hpp = remplacer_une_fois(t_hpp, "    std::string matricule;", "    Matricule matricule;", chemin_hpp)
if "[[nodiscard]] const std::string& matricule() const" not in t_hpp:
    t_hpp = remplacer_une_fois(
        t_hpp,
        "    [[nodiscard]] const std::string& nom() const",
        "    [[nodiscard]] const std::string& matricule() const { return identite_.matricule.texte(); }\n"
        "    [[nodiscard]] const std::string& nom() const",
        chemin_hpp,
    )
ecrire(chemin_hpp, t_hpp)

chemin_cpp = "src/etudiant.cpp"
t_cpp = lire(chemin_cpp)
if "identite_.matricule.texte()" not in t_cpp:
    t_cpp = remplacer_une_fois(
        t_cpp,
        "if (identite_.matricule.empty() || identite_.nom.empty() || identite_.prenom.empty()) {\n"
        "        throw std::invalid_argument(\n"
        "            \"Étudiant : le matricule, le nom et le prénom sont obligatoires\");\n"
        "    }",
        "if (identite_.nom.empty() || identite_.prenom.empty()) {\n"
        "        throw std::invalid_argument(std::format(\n"
        "            \"Étudiant {} : le nom et le prénom sont obligatoires\",\n"
        "            identite_.matricule.texte()));\n"
        "    }",
        chemin_cpp,
    )
    if "#include <format>" not in t_cpp:
        t_cpp = remplacer_une_fois(t_cpp, '#include "uincampus/etudiant.hpp"', '#include "uincampus/etudiant.hpp"\n\n#include <format>', chemin_cpp)
ecrire(chemin_cpp, t_cpp)
PYEOF

# 3. Mise à jour de Promotion
cat > include/uincampus/promotion.hpp <<'INNER_EOF'
#pragma once

#include "uincampus/etudiant.hpp"

#include <cstddef>
#include <string>
#include <string_view>
#include <vector>

namespace uin {

class Promotion {
public:
    static constexpr std::size_t effectifMax = 200;

    struct LigneClassement {
        int rang;
        const Etudiant* etudiant;
    };

    explicit Promotion(std::string nom);

    [[nodiscard]] const std::string& nom() const { return nom_; }
    [[nodiscard]] std::size_t effectif() const { return etudiants_.size(); }
    [[nodiscard]] const std::vector<Etudiant>& etudiants() const { return etudiants_; }

    void inscrire(Etudiant etudiant);

    [[nodiscard]] bool estInscrit(std::string_view matricule) const;

    [[nodiscard]] const Etudiant* chercher(std::string_view matricule) const;

    [[nodiscard]] Etudiant retirer(std::string_view matricule);

    [[nodiscard]] std::vector<LigneClassement> classement() const;

private:
    std::string nom_;
    std::vector<Etudiant> etudiants_;
};

} // namespace uin
INNER_EOF

cat > src/promotion.cpp <<'INNER_EOF'
#include "uincampus/promotion.hpp"
#include "uincampus/calculs.hpp"

#include <algorithm>
#include <format>
#include <stdexcept>
#include <type_traits>
#include <utility>

namespace uin {

static_assert(std::is_nothrow_move_constructible_v<Note>);
static_assert(std::is_nothrow_move_constructible_v<UE>);
static_assert(std::is_nothrow_move_constructible_v<Matricule>);
static_assert(std::is_nothrow_move_assignable_v<Matricule>);
static_assert(std::is_nothrow_move_constructible_v<Etudiant>);
static_assert(std::is_nothrow_move_assignable_v<Etudiant>);

Promotion::Promotion(std::string nom) : nom_{std::move(nom)}
{
    if (nom_.empty()) {
        throw std::invalid_argument("Promotion : le nom est obligatoire");
    }
}

void Promotion::inscrire(Etudiant etudiant)
{
    if (etudiants_.size() >= effectifMax) {
        throw std::length_error(
            std::format("{}: effectif maximal atteint ({} étudiants)", nom_, effectifMax));
    }
    if (estInscrit(etudiant.matricule())) {
        throw std::invalid_argument(std::format(
            "Le matricule {} est déjà inscrit en {}", etudiant.matricule(), nom_));
    }
    etudiants_.push_back(std::move(etudiant));
}

bool Promotion::estInscrit(std::string_view matricule) const
{
    return chercher(matricule) != nullptr;
}

const Etudiant* Promotion::chercher(std::string_view matricule) const
{
    for (const Etudiant& e : etudiants_) {
        if (e.matricule() == matricule) {
            return &e;
        }
    }
    return nullptr;
}

Etudiant Promotion::retirer(std::string_view matricule)
{
    for (auto it = etudiants_.begin(); it != etudiants_.end(); ++it) {
        if (it->matricule() == matricule) {
            Etudiant retire = std::move(*it);
            etudiants_.erase(it);
            return retire;
        }
    }
    throw std::out_of_range(
        std::format("Aucun étudiant de matricule {} en {}", matricule, nom_));
}

auto Promotion::classement() const -> std::vector<LigneClassement>
{
    std::vector<const Etudiant*> tries;
    tries.reserve(etudiants_.size());
    for (const Etudiant& e : etudiants_) {
        if (e.aDesResultats()) {
            tries.push_back(&e);
        }
    }
    std::ranges::stable_sort(tries, [](const Etudiant* a, const Etudiant* b) {
        return a->moyenne() > b->moyenne();
    });

    std::vector<LigneClassement> lignes;
    lignes.reserve(tries.size());
    for (std::size_t i{0}; i < tries.size(); ++i) {
        const bool exAequo =
            i > 0 && arrondir(tries[i]->moyenne()) == arrondir(tries[i - 1]->moyenne());
        const int rang = exAequo ? lignes.back().rang : static_cast<int>(i) + 1;
        lignes.push_back(LigneClassement{.rang = rang, .etudiant = tries[i]});
    }
    return lignes;
}

} // namespace uin
INNER_EOF

# 4. En-tête parapluie et CMakeLists.txt
python3 - <<'PYEOF'
import sys

chemin_hpp = "include/uincampus/uincampus.hpp"
with open(chemin_hpp, encoding="utf-8") as f:
    texte = f.read()

if "uincampus/matricule.hpp" not in texte:
    cible = '#include "uincampus/etudiant.hpp"'
    if texte.count(cible) != 1:
        print("ERREUR : repère introuvable dans include/uincampus/uincampus.hpp.")
        sys.exit(1)
    texte = texte.replace(cible, '#include "uincampus/etudiant.hpp"\n#include "uincampus/matricule.hpp"')
    with open(chemin_hpp, "w", encoding="utf-8") as f:
        f.write(texte)
PYEOF

if ! grep -q "matricule.cpp" src/CMakeLists.txt; then
    if grep -q "etudiant.cpp" src/CMakeLists.txt; then
        sed -i 's|etudiant\.cpp|etudiant.cpp\n    matricule.cpp|' src/CMakeLists.txt
    else
        echo "ATTENTION : ajoutez manuellement matricule.cpp à la liste des sources dans src/CMakeLists.txt."
    fi
fi

# 5. Programme principal (app/main.cpp) avec construction explicite de Identite puis Etudiant
if grep -q "lireNom" include/uincampus/saisie.hpp; then
    FONCTION_NOM="lireNom"
else
    FONCTION_NOM="lireTexteNonVide"
fi

if grep -q "lireTexte" include/uincampus/saisie.hpp; then
    FONCTION_LIBRE='uin::lireTexte("  Matricule (Entrée = attribution automatique) : ")'
else
    FONCTION_LIBRE='uin::lireTexteOptionnel("  Matricule (Entrée = attribution automatique) : ")'
fi

cat > app/main.cpp <<'INNER_EOF'
#include "uincampus/uincampus.hpp"

#include <cstddef>
#include <cstdio>
#include <cstdlib>
#include <exception>
#include <format>
#include <print>
#include <span>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

namespace {

enum class Suite { Continuer, Terminer, Erreur };

void afficherAide()
{
    std::println("Usage : uin-campus [--version] [--aide]");
    std::println("  --version    affiche la version et les informations de construction");
    std::println("  --aide       affiche cette aide");
}

[[nodiscard]] Suite traiterOptions(std::span<char*> arguments)
{
    if (arguments.size() <= 1) {
        return Suite::Continuer;
    }
    for (const std::string_view option : arguments.subspan(1)) {
        if (option == "--version") {
            std::println("{}", uin::informationsConstruction());
            return Suite::Terminer;
        }
        if (option == "--aide") {
            afficherAide();
            return Suite::Terminer;
        }
        std::println(stderr, "Option inconnue : {}", option);
        afficherAide();
        return Suite::Erreur;
    }
    return Suite::Continuer;
}

[[nodiscard]] uin::Matricule saisirMatricule(uin::Matricule::Generateur& generateur)
{
    while (true) {
        const std::string saisie = @SAISIE_LIBRE@;
        if (saisie.empty()) {
            uin::Matricule attribue = generateur.suivant();
            std::println("  Matricule attribué : {}", attribue.texte());
            return attribue;
        }
        if (uin::Matricule::estValide(saisie)) {
            return uin::Matricule{saisie};
        }
        std::println("  Format attendu : {}-AAAA-NNN (ex. {}-2026-001)",
                     uin::Matricule::prefixe, uin::Matricule::prefixe);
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

    if (coefficient == 0) {
        return uin::UE{std::move(code), std::move(intitule), credits};
    }
    return uin::UE{std::move(code), std::move(intitule), credits,
                   static_cast<double>(coefficient)};
}

void afficherReleve(const uin::Etudiant& etudiant)
{
    std::println("\n{:=<72}", "");
    std::println("Relevé de notes — {} ({})", etudiant.nomComplet(), etudiant.matricule());
    std::println("{:=<72}", "");
    std::println("{:<8} {:<30} {:>5} {:>8} {:>6} {}", "Code", "Intitulé", "Coef", "Crédits",
                 "Note", "Statut");
    std::println("{:-<72}", "");

    for (const auto& [ue, note] : etudiant.resultats()) {
        std::println("{:<8} {:<30} {:>5} {:>8} {:>6.2f} {}", ue.code(), ue.intitule(),
                     ue.coefficient(), ue.credits(), note.valeur(),
                     note.estValidante() ? "Validée" : "Non validée");
    }

    std::println("{:-<72}", "");
    if (etudiant.aDesResultats()) {
        std::println("Moyenne : {:.2f}   Crédits : {} / {}   Mention : {}",
                     uin::arrondir(etudiant.moyenne()), etudiant.creditsObtenus(),
                     etudiant.creditsInscrits(), uin::libelle(etudiant.mention()));
    } else {
        std::println("Aucun résultat enregistré.");
    }
}

void afficherClassement(const uin::Promotion& promotion)
{
    std::println("\n{:=<64}", "");
    std::println("Classement — {} ({} étudiant(s))", promotion.nom(), promotion.effectif());
    std::println("{:=<64}", "");

    for (const auto& [rang, etudiant] : promotion.classement()) {
        std::println("{:>3}. {:<32} {:>6.2f} {}", rang, etudiant->nomComplet(),
                     uin::arrondir(etudiant->moyenne()), uin::libelle(etudiant->mention()));
    }
}

} // namespace

int main(int argc, char* argv[])
{
    switch (traiterOptions(std::span{argv, static_cast<std::size_t>(argc)})) {
        case Suite::Terminer:  return EXIT_SUCCESS;
        case Suite::Erreur:    return EXIT_FAILURE;
        case Suite::Continuer: break;
    }

    try {
        std::println("UIN-Campus {} — Saisie d'une promotion\n", uin::version());

        uin::Promotion promotion{uin::lireTexteNonVide("Nom de la promotion : ")};
        const int annee = uin::lireEntier("Année d'inscription (2000 à 2100) : ", 2000, 2100);
        uin::Matricule::Generateur generateur{annee};

        const int nbUE = uin::lireEntier("Nombre d'UE du semestre (1 à 30) : ", 1, 30);
        std::vector<uin::UE> ues;
        ues.reserve(static_cast<std::size_t>(nbUE));
        for (int i{1}; i <= nbUE; ++i) {
            ues.push_back(saisirUE(i));
        }

        const int nbEtudiants = uin::lireEntier("\nNombre d'étudiants (1 à 100) : ", 1, 100);
        for (int i{1}; i <= nbEtudiants; ++i) {
            std::println("\nÉtudiant {}", i);
            uin::Identite identite{
                .matricule = saisirMatricule(generateur),
                .nom = uin::@NOM@("  Nom : "),
                .prenom = uin::@NOM@("  Prénom : "),
            };
            uin::Etudiant etudiant{std::move(identite)};
            for (const uin::UE& ue : ues) {
                const double note = uin::lireNote(
                    std::format("  Note en {} : ", ue.code()));
                etudiant.enregistrerResultat(ue, uin::Note{note});
            }
            try {
                promotion.inscrire(std::move(etudiant));
            } catch (const std::exception& e) {
                std::println(stderr, "  {} — étudiant ignoré", e.what());
            }
        }

        for (const uin::Etudiant& e : promotion.etudiants()) {
            afficherReleve(e);
        }
        afficherClassement(promotion);
    } catch (const std::exception& e) {
        std::println(stderr, "Erreur : {}", e.what());
        return EXIT_FAILURE;
    }

    return EXIT_SUCCESS;
}
INNER_EOF

sed -i "s|@NOM@|$FONCTION_NOM|g" app/main.cpp
sed -i "s|@SAISIE_LIBRE@|$FONCTION_LIBRE|g" app/main.cpp

echo "Chapitre 10 (fil rouge) ajouté avec succès."
