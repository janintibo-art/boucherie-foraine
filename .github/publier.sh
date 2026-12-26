#!/bin/bash
# Publie le zip du jeu dans Releases : publier.sh v1 boucherie_foraine_v1.zip
# GitHub coupe parfois l'envoi d'un gros fichier (erreur 408). Le zip part donc dans un brouillon invisible, l'envoi est
# réessayé, et la version n'est publiée qu'une fois le zip arrivé entier. Un brouillon laissé par un essai précédent est refait.
set -u
version=$1 zip=$2 pause=${PAUSE:-15}
taille=$(stat -c %s "$zip") || exit 1
brouillon=$(gh release view "$version" --json isDraft --jq .isDraft 2>/dev/null || echo absent)
if [ "$brouillon" = false ]; then echo "::error::La version $version est déjà publiée. Relance avec le numéro suivant."; exit 1; fi
if [ "$brouillon" = true ]; then gh release delete "$version" --yes || exit 1; fi
gh release create "$version" --draft --target "$GITHUB_SHA" --title "Boucherie Foraine $version" --notes-file NOUVEAUTES.md || exit 1
for n in 1 2 3 4 5 6; do
  sleep $(( (n - 1) * pause ))
  if [ $((n % 2)) = 0 ]; then export GODEBUG=http2client=0; else unset GODEBUG; fi # un essai sur deux en HTTP/1.1, plus tolérant
  timeout 600 gh release upload "$version" "$zip" --clobber
  recu=$(gh release view "$version" --json assets --jq ".assets[] | select(.name == \"$zip\") | .size" 2>/dev/null)
  if [ "$recu" = "$taille" ]; then
    gh release edit "$version" --draft=false --latest && echo "Version $version publiée ($taille octets, envoi réussi à l'essai $n)." && exit 0
  fi
  echo "::warning::Envoi du zip interrompu par GitHub (essai $n sur 6)."
done
echo "::error::GitHub n'a pas accepté le zip après 6 essais. Relance la même commande un peu plus tard."; exit 1
