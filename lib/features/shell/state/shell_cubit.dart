import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// التاب المفتوح في الشل، وبس: الشاشة بترسم الرقم ده.
class ShellState extends Equatable {
  const ShellState({this.tab = 0});

  final int tab;

  @override
  List<Object?> get props => [tab];
}

class ShellCubit extends Cubit<ShellState> {
  ShellCubit() : super(const ShellState());

  void selectTab(int i) {
    if (i == state.tab) return;
    emit(ShellState(tab: i));
  }
}
