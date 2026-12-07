import 'package:flutter/material.dart';

import 'hasibu_theme_palette.dart';
import 'hasibu_user_guide_widgets.dart';

/// Bilgi yoğun ekranlar için birleşik tam sayfa (`Scaffold`) kabuğu.
///
/// Mobilde tam ekran, masaüstünde ise okunaklı azami genişlik (`maxWidth`) ile
/// ortalanmış temiz sayfa düzeni sağlar. Kısa işlemler `showModalBottomSheet` ile kalır.
class HasibuFullPageScaffold extends StatelessWidget {
  final Widget title;
  final List<Widget>? actions;
  final Widget body;
  final Widget? bottomBar;
  final double maxWidth;
  final bool useCloseIcon;
  final String? guideTopicId;

  const HasibuFullPageScaffold({
    super.key,
    required this.title,
    this.actions,
    required this.body,
    this.bottomBar,
    this.maxWidth = 920,
    this.useCloseIcon = false,
    this.guideTopicId,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final List<Widget>? resolvedActions =
        (actions == null && guideTopicId == null)
            ? null
            : <Widget>[
                ...?actions,
                if (guideTopicId != null)
                  HasibuGuideInfoButton(topicId: guideTopicId!),
              ];
    return Scaffold(
      backgroundColor: pal.bg,
      appBar: AppBar(
        backgroundColor: pal.card,
        foregroundColor: pal.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          tooltip: useCloseIcon ? 'Kapat' : 'Geri',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: Icon(
            useCloseIcon ? Icons.close_rounded : Icons.arrow_back_rounded,
          ),
        ),
        title: title,
        actions: resolvedActions,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: pal.border),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: bottomBar == null,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: SizedBox(width: double.infinity, child: body),
          ),
        ),
      ),
      bottomNavigationBar: bottomBar == null
          ? null
          : Container(
              decoration: BoxDecoration(
                color: pal.card,
                border: Border(top: BorderSide(color: pal.border)),
              ),
              padding: EdgeInsets.fromLTRB(
                16,
                10,
                16,
                10 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxWidth),
                  child: bottomBar,
                ),
              ),
            ),
    );
  }
}
