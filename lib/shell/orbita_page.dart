import 'package:material_ui/material_ui.dart';

import 'package:orbita/shell/strings.dart';
import 'package:orbita/shell/orbita_colors.dart';
import 'package:orbita/shell/orbita_scope.dart';
import 'package:orbita/shell/orbita_widgets.dart';

/// A titled screen with a round back control, the coin count, and the night
/// background.
class OrbitaPage extends StatelessWidget {
  const OrbitaPage({
    required this.title,
    required this.child,
    this.showCoins = true,
    super.key,
  });

  final String title;
  final Widget child;
  final bool showCoins;

  @override
  Widget build(BuildContext context) {
    final services = OrbitaScope.watch(context);
    return Scaffold(
      backgroundColor: OrbitaColors.inkDeep,
      body: NightBackground(
        shapes: 5,
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 16, 4),
                child: Row(
                  children: <Widget>[
                    RoundIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: Strings.of(context).back,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: OrbitaColors.cream,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (showCoins && services != null)
                      CoinPill(coins: services.progress.save.coins),
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
