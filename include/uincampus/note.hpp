#pragma once

#include "uincampus/regles.hpp"

#include <compare>
#if !defined(__clang__)
#include <expected>
#endif
#include <format>
#include <iosfwd>
#include <string>
#if defined(__clang__)
#include <variant>
#endif

namespace uin {

/// Note sur 20.
/// Invariant : noteMin <= valeur() <= noteMax. Objet valeur immuable, ordonné.
class Note {
  public:
    /// @throws std::invalid_argument si la valeur est hors de [noteMin, noteMax]
    explicit Note(double valeur);
#if defined(__clang__)
    [[nodiscard]] static std::variant<Note, std::string> essayer(double valeur);
#else
    [[nodiscard]] static std::expected<Note, std::string> essayer(double valeur);
#endif

    /// @throws std::invalid_argument si le barème ou la note obtenue sont invalides
    [[nodiscard]] static Note depuisBareme(double valeur, double bareme);

    [[nodiscard]] double valeur() const { return valeur_; }
    [[nodiscard]] bool estValidante() const { return valeur_ >= seuilValidation; }
    [[nodiscard]] Mention mention() const { return mentionPour(valeur_); }

    /// Toutes les comparaisons (==, !=, <, <=, >, >=), membre par membre.
    /// Catégorie std::partial_ordering (membre double), mais l'invariant exclut NaN.
    friend auto operator<=>(const Note&, const Note&) = default;
    friend std::ostream& operator<<(std::ostream& flux, const Note& note);

  private:
    double valeur_;
};

namespace litteraux {

/// 14.5_note, 16_note. @throws std::invalid_argument si la valeur est hors barème.
[[nodiscard]] Note operator""_note(long double valeur);
[[nodiscard]] Note operator""_note(unsigned long long valeur);

} // namespace litteraux

} // namespace uin

/// Affichage avec std::format / std::print : accepte les spécifications de double ({:.2f},
/// {:>6}...).
template <> struct std::formatter<uin::Note> : std::formatter<double> {
    auto format(const uin::Note& note, std::format_context& ctx) const
    {
        return std::formatter<double>::format(note.valeur(), ctx);
    }
};
