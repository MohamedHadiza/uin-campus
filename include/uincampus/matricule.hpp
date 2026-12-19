#pragma once

#include <compare>
#include <format>
#include <iosfwd>
#include <string>
#include <string_view>

namespace uin {

class Matricule {
  public:
    static constexpr std::string_view prefixe = "UIN";
    static constexpr int numeroMax = 999;

    explicit Matricule(std::string texte);

    [[nodiscard]] static bool estValide(std::string_view texte);

    [[nodiscard]] const std::string& texte() const noexcept { return texte_; }
    [[nodiscard]] int annee() const;
    [[nodiscard]] int numero() const;

    /// Ordre alphabétique, donc chronologique par année puis par numéro.
    friend auto operator<=>(const Matricule&, const Matricule&) = default;
    friend bool operator==(const Matricule&, const Matricule&) = default;

    /// Comparaison directe avec un texte : m == "UIN-2026-001" et "UIN-2026-001" == m.
    friend bool operator==(const Matricule& m, std::string_view texte) { return m.texte_ == texte; }
    friend std::ostream& operator<<(std::ostream& flux, const Matricule& m);

    class Generateur;

  private:
    std::string texte_;
};

class Matricule::Generateur {
  public:
    Generateur(int annee, int dernierNumero = 0);

    [[nodiscard]] Matricule suivant();
    [[nodiscard]] int annee() const noexcept { return annee_; }
    [[nodiscard]] int dernierNumero() const noexcept { return dernierNumero_; }

  private:
    int annee_;
    int dernierNumero_;
};

} // namespace uin

template <> struct std::formatter<uin::Matricule> : std::formatter<std::string_view> {
    auto format(const uin::Matricule& m, std::format_context& ctx) const
    {
        return std::formatter<std::string_view>::format(m.texte(), ctx);
    }
};
