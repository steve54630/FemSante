package com.audreyRetournayDiet.femSante.data.recipe

/**
 * Recette proposée pour la journée. Le choix est fait par `PhaseSelection.recipeOfDay` (`:shared`).
 *
 * @param personalized `true` si la recette a été choisie **selon la phase du cycle**, `false`
 *   s'il s'agit d'un repli (phase indéterminée, profil sans cycle, ou aucune recette de la
 *   phase). Le repli sert à toujours proposer quelque chose sans jamais afficher d'information
 *   de phase potentiellement fausse (principe « zéro anxiété »).
 */
data class RecipeOfDay(val recipe: Recipe, val personalized: Boolean)
