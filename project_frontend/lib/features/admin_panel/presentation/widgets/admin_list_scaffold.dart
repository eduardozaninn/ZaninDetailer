import 'dart:ui';

import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Layout compartilhado pelas telas de listagem admin (marcas, serviços,
/// usuários): AppBar, spinner no primeiro carregamento, "puxar para
/// atualizar" e lista rolável.
class AdminListScaffold extends StatelessWidget {
  final String title;
  final bool isLoading;
  final bool isEmpty;
  final Future<void> Function() onRefresh;
  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;
  final Widget? floatingActionButton;
  final EdgeInsetsGeometry padding;

  const AdminListScaffold({
    super.key,
    required this.title,
    required this.isLoading,
    required this.isEmpty,
    required this.onRefresh,
    required this.itemCount,
    required this.itemBuilder,
    this.floatingActionButton,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 100),
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top + kToolbarHeight;

    return Scaffold(
      backgroundColor: AppTheme.background,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(title,
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: AppTheme.primaryRed),
      ),
      body: Stack(
        children: [
          Positioned(
            top: -100,
            right: -80,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.primaryRed.withValues(alpha: 0.15)),
              child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
                  child: Container(color: Colors.transparent)),
            ),
          ),
          isLoading && isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: AppTheme.primaryRed))
              : RefreshIndicator(
                  color: AppTheme.primaryRed,
                  onRefresh: onRefresh,
                  child: ListView.builder(
                    padding: padding.add(EdgeInsets.only(top: topInset)),
                    itemCount: itemCount,
                    itemBuilder: itemBuilder,
                  ),
                ),
        ],
      ),
      floatingActionButton: floatingActionButton,
    );
  }
}
