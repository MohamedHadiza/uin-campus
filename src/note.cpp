#include "uincampus/note.hpp"

#if !defined(__clang__)
#include <expected>
#endif
#include <format>
#include <stdexcept>
#if defined(__clang__)
#include <variant>
#endif

namespace uin {

Note::Note(double valeur) : valeur_{valeur}
{
    if (!estNoteValide(valeur_)) {
        throw std::invalid_argument(
            std::format("Note invalide : {} (attendu entre {} et {})", valeur_, noteMin, noteMax));
    }
}

Note Note::depuisBareme(double valeur, double bareme)
{
    if (!(bareme > 0.0)) {
        throw std::invalid_argument(std::format("Barème invalide : {}", bareme));
    }
    return Note{valeur * noteMax / bareme}; // le constructeur vérifie le résultat
}

} // namespace uin

#include <ostream>

namespace uin {

std::ostream& operator<<(std::ostream& flux, const Note& note)
{
    return flux << note.valeur_;
}

namespace litteraux {

Note operator""_note(long double valeur)
{
    return Note{static_cast<double>(valeur)};
}

Note operator""_note(unsigned long long valeur)
{
    return Note{static_cast<double>(valeur)};
}

} // namespace litteraux

} // namespace uin

namespace uin {

#if defined(__clang__)
std::variant<Note, std::string> Note::essayer(double valeur)
#else
std::expected<Note, std::string> Note::essayer(double valeur)
#endif
{
    try {
        return Note{valeur};
    } catch (const std::exception& e) {
#if defined(__clang__)
        return std::string{e.what()};
#else
        return std::unexpected(std::string{e.what()});
#endif
    }
}

} // namespace uin
