import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesState {
  final Set<String> favoritedIds;
  const FavoritesState({this.favoritedIds = const {}});

  FavoritesState copyWith({Set<String>? favoritedIds}) =>
      FavoritesState(favoritedIds: favoritedIds ?? this.favoritedIds);

  bool isFavorited(String itemId) => favoritedIds.contains(itemId);
}

class FavoritesCubit extends Cubit<FavoritesState> {
  final String _tableNumber;

  FavoritesCubit(this._tableNumber) : super(const FavoritesState()) {
    _load();
  }

  String get _key => 'table_lens_favorites_$_tableNumber';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList(_key) ?? [];
      emit(FavoritesState(favoritedIds: Set.from(ids)));
    } catch (_) {}
  }

  Future<void> toggle(String itemId) async {
    final current = Set<String>.from(state.favoritedIds);
    if (current.contains(itemId)) {
      current.remove(itemId);
    } else {
      current.add(itemId);
    }
    emit(state.copyWith(favoritedIds: current));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, current.toList());
    } catch (_) {}
  }
}
