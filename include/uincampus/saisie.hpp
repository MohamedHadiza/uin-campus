#pragma once

#include "uincampus/note.hpp"

#if !defined(__clang__)
#include <expected>
#endif
#include <optional>
#include <string>
#include <string_view>
#if defined(__clang__)
#include <variant>
#endif

namespace uin {

/// Lit une ligne de texte. @throws SaisieInterrompue en fin d'entrée.
[[nodiscard]] std::string lireTexte(std::string_view invite);

/// Lit une ligne non vide. @throws SaisieInterrompue en fin d'entrée.
[[nodiscard]] std::string lireTexteNonVide(std::string_view invite);

/// Lit un entier dans [min; max], en redemandant si nécessaire. @throws SaisieInterrompue.
[[nodiscard]] int lireEntier(std::string_view invite, int min, int max);

/// Lit une note valide (virgule acceptée), en redemandant si nécessaire. @throws SaisieInterrompue.
[[nodiscard]] Note lireNote(std::string_view invite);

/// Conversion d'un texte en entier : la valeur, ou rien.
[[nodiscard]] std::optional<int> versEntier(std::string_view texte);

/// Conversion d'un texte en réel (virgule acceptée) : la valeur, ou un message d'erreur.
#if defined(__clang__)
[[nodiscard]] std::variant<double, std::string> versReel(std::string_view texte);
#else
[[nodiscard]] std::expected<double, std::string> versReel(std::string_view texte);
#endif

} // namespace uin
