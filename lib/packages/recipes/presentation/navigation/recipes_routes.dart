import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:coozy_the_cafe/packages/core/navigation/app_routes.dart';
import 'package:coozy_the_cafe/packages/recipes/domain/entities/recipe.dart';
import 'package:coozy_the_cafe/packages/recipes/domain/repositories/recipes_repository.dart';
import 'package:coozy_the_cafe/packages/shared/coozy_shared.dart' as shared;

import '../bloc/recipes_full_list_cubit.dart';
import '../bloc/recipes_bookmark_list_cubit.dart';
import '../pages/recipes_list/recipes_list_screen.dart';
import '../pages/recipes_bookmark_list/recipes_bookmark_list_screen.dart';
import '../pages/recipes_info/recipes_info_screen.dart';
import '../pages/add_edit_recipe/add_edit_recipe_screen.dart';

class RecipesRoutes {
  static Future<Recipe?> _findRecipeById(int queryId) async {
    final list = await GetIt.instance<RecipesRepository>().getRecipes();
    for (final r in list) {
      if (r.id == queryId || r.recipeId == queryId) {
        return r;
      }
    }
    return null;
  }

  static List<RouteBase> get routes => [
    GoRoute(
      path: AppRoutePath.recipesListScreenRoute,
      name: AppRouteName.recipesList,
      builder: (context, state) => MultiBlocProvider(
        providers: [
          BlocProvider<RecipesFullListCubit>(
            create: (context) => GetIt.instance<RecipesFullListCubit>(),
          ),
          BlocProvider<RecipesBookmarkListCubit>(
            create: (context) => GetIt.instance<RecipesBookmarkListCubit>(),
          ),
        ],
        child: const RecipesListScreen(),
      ),
      routes: [
        GoRoute(
          path: AppRoutePath.recipesBookmarkListScreenRoute,
          name: AppRouteName.recipesBookmarkList,
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider<RecipesFullListCubit>(
                create: (context) => GetIt.instance<RecipesFullListCubit>(),
              ),
              BlocProvider<RecipesBookmarkListCubit>(
                create: (context) => GetIt.instance<RecipesBookmarkListCubit>(),
              ),
            ],
            child: const RecipesBookmarkListScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutePath.recipesInfoScreenRoute,
          name: AppRouteName.recipesInfo,
          builder: (context, state) {
            final extra = state.extra is Map<String, dynamic>
                ? state.extra as Map<String, dynamic>
                : null;
            final model = extra?['model'] as Recipe?;
            final index =
                (extra?['index'] as int?) ??
                int.tryParse(state.uri.queryParameters['index'] ?? '');
            final queryId = int.tryParse(state.uri.queryParameters['id'] ?? '');

            Widget buildProviders(Recipe resolved) => MultiBlocProvider(
              providers: [
                BlocProvider<RecipesFullListCubit>(
                  create: (context) => GetIt.instance<RecipesFullListCubit>(),
                ),
                BlocProvider<RecipesBookmarkListCubit>(
                  create: (context) =>
                      GetIt.instance<RecipesBookmarkListCubit>(),
                ),
              ],
              child: RecipesInfoScreen(model: resolved, currentIndex: index),
            );

            if (model != null) {
              return buildProviders(model);
            }
            if (queryId == null) {
              return shared.ErrorPage(
                onPressedRetryButton: () =>
                    context.go(AppRoutePath.recipesListScreenRoute),
              );
            }
            return shared.RouteEntityLoader<Recipe>(
              loader: () => _findRecipeById(queryId),
              builder: (context, loadedRecipe) {
                if (loadedRecipe == null) {
                  return shared.ErrorPage(
                    onPressedRetryButton: () =>
                        context.go(AppRoutePath.recipesListScreenRoute),
                  );
                }
                return buildProviders(loadedRecipe);
              },
            );
          },
        ),
        GoRoute(
          path: AppRoutePath.recipesAddOrEditScreenRoute,
          name: AppRouteName.recipesAddOrEdit,
          builder: (context, state) {
            final model = state.extra is Recipe ? state.extra as Recipe : null;
            final queryId = int.tryParse(state.uri.queryParameters['id'] ?? '');
            return BlocProvider<RecipesFullListCubit>(
              create: (context) => GetIt.instance<RecipesFullListCubit>(),
              child: model != null || queryId == null
                  ? AddEditRecipeScreen(recipe: model)
                  : shared.RouteEntityLoader<Recipe>(
                      loader: () => _findRecipeById(queryId),
                      builder: (context, loadedRecipe) =>
                          AddEditRecipeScreen(recipe: loadedRecipe),
                    ),
            );
          },
        ),
      ],
    ),
  ];
}
