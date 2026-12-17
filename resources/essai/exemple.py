"""Exemple Python : ouvre-le dans nvim, essaie complétion, erreurs, formatage (Espace l f)."""


def moyenne(valeurs):
    total = 0
    for v in valeurs:
        total += v
    return total / len(valeurs)


def affiche(nom, valeurs):
    print(f"{nom}: {moyenne(valeurs)}")
    print(variable_inconnue)  # erreur volontaire : doit être signalée


affiche("test", [1, 2, 3])
