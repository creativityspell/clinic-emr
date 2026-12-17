import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/util.dart';
import '../data/app_state.dart';
import '../data/constants.dart';

// ------------------------------------------------------------------ colours and text

class C {
  static bool _dark = false;
  static bool get isDark => _dark;
  static void setDark(bool v) => _dark = v;

  static Color get bg => _dark ? const Color(0xFF101214) : const Color(0xFFFAFAF9);
  static Color get card => _dark ? const Color(0xFF1A1C1F) : const Color(0xFFFFFFFF);
  static Color get ink => _dark ? const Color(0xFFE7E9EC) : const Color(0xFF18181B);
  static Color get mute => _dark ? const Color(0xFF9AA1A9) : const Color(0xFF71717A);
  static Color get faint => _dark ? const Color(0xFF6B7280) : const Color(0xFFA1A1AA);
  static Color get line => _dark ? const Color(0xFF2A2E33) : const Color(0xFFECECEA);
  static Color get acc => _dark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
  static Color get accl => _dark ? const Color(0xFF123B35) : const Color(0xFFE8F4F2);
  static Color get red => _dark ? const Color(0xFFF87171) : const Color(0xFFB42318);
  static Color get redl => _dark ? const Color(0xFF3A1F1F) : const Color(0xFFFDF0EE);
  static Color get amb => _dark ? const Color(0xFFFBBF24) : const Color(0xFF92600A);
  static Color get ambl => _dark ? const Color(0xFF3A2F14) : const Color(0xFFFDF6E7);
  static Color get soft => _dark ? const Color(0xFF262A2F) : const Color(0xFFF4F4F3);
  static Color get blue => _dark ? const Color(0xFF93A3FD) : const Color(0xFF3B4FA8);
  static Color get bluel => _dark ? const Color(0xFF232844) : const Color(0xFFEEF1FB);
}

TextStyle ts({double size = 14, FontWeight w = FontWeight.w400, Color? color, double? height, double? ls, FontStyle? style, TextDecoration? deco, String? family}) =>
    TextStyle(fontSize: size, fontWeight: w, color: color ?? C.ink, height: height ?? 1.4, letterSpacing: ls, fontStyle: style, decoration: deco, fontFamily: family);

const FontWeight w5 = FontWeight.w500;
const FontWeight w6 = FontWeight.w600;
const FontWeight w65 = FontWeight.w700;

ThemeData buildTheme({bool dark = false}) {
  C.setDark(dark);
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E), brightness: dark ? Brightness.dark : Brightness.light);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    canvasColor: C.card,
    splashFactory: InkRipple.splashFactory,
    visualDensity: VisualDensity.standard,
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(8),
      radius: const Radius.circular(8),
      thumbColor: WidgetStatePropertyAll(C.faint.withValues(alpha: .45)),
      crossAxisMargin: 2,
    ),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(color: C.ink, borderRadius: BorderRadius.circular(8)),
      textStyle: ts(size: 12, color: C.bg),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.macOS: FadeUpwardsPageTransitionsBuilder(),
    }),
  );
}

// ------------------------------------------------------------------ spacing helpers

class VGap extends StatelessWidget {
  final double h;
  const VGap(this.h, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(height: h);
}

class HGap extends StatelessWidget {
  final double w;
  const HGap(this.w, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(width: w);
}

bool narrowOf(BuildContext c) => MediaQuery.of(c).size.width < 900;

// ------------------------------------------------------------------ card, headings

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final Color? color;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(20), this.margin = EdgeInsets.zero, this.color});
  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? C.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: C.line),
          boxShadow: C.isDark ? null : const [BoxShadow(color: Color(0x0C000000), blurRadius: 16, offset: Offset(0, 4))],
        ),
        child: child,
      );
}

/// Small upper-case section heading with an optional info icon.
class H extends StatelessWidget {
  final String title;
  final String? info;
  const H(this.title, {super.key, this.info});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(title.toUpperCase(), style: ts(size: 12, w: w6, color: C.mute, ls: .7))),
          if (info != null) ...[const HGap(6), InfoIcon(info!)],
        ]),
      );
}

/// Field label with an optional info icon.
class Lbl extends StatelessWidget {
  final String text;
  final String? info;
  final double top;
  const Lbl(this.text, {super.key, this.info, this.top = 14});
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top, bottom: 5),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(text, style: ts(size: 12, w: w5, color: C.mute))),
          if (info != null) ...[const HGap(5), InfoIcon(info!)],
        ]),
      );
}

class SectionHead extends StatelessWidget {
  final String title;
  final String? sub;
  final Widget? right;
  final String? info;
  const SectionHead(this.title, {super.key, this.sub, this.right, this.info});
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: sub != null ? 2 : 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(title, style: ts(size: narrowOf(context) ? 19 : 22, w: w65, ls: -.4))),
            if (info != null) ...[const HGap(8), InfoIcon(info!)],
            const Spacer(),
            if (right != null) right!,
          ]),
          if (sub != null) Padding(padding: const EdgeInsets.only(top: 2, bottom: 18), child: Text(sub!, style: ts(color: C.mute))),
        ]),
      );
}

class Hint extends StatelessWidget {
  final String text;
  final TextAlign? align;
  const Hint(this.text, {super.key, this.align});
  @override
  Widget build(BuildContext context) => Text(text, textAlign: align, style: ts(size: 12, color: C.faint));
}

class Mute extends StatelessWidget {
  final String text;
  final double size;
  const Mute(this.text, {super.key, this.size = 13});
  @override
  Widget build(BuildContext context) => Text(text, style: ts(size: size, color: C.mute));
}

class EmptyBox extends StatelessWidget {
  final String text;
  const EmptyBox(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.all(36), alignment: Alignment.center, child: Text(text, textAlign: TextAlign.center, style: ts(color: C.mute)));
}

// ------------------------------------------------------------------ note boxes

class Warn extends StatelessWidget {
  final Widget child;
  const Warn(this.child, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: C.redl, borderRadius: BorderRadius.circular(10)),
        child: DefaultTextStyle(style: ts(size: 13, color: C.red), child: child),
      );
}

class Note2 extends StatelessWidget {
  final Widget child;
  const Note2(this.child, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(10)),
        child: DefaultTextStyle(style: ts(size: 13, color: C.mute), child: child),
      );
}

Widget warnText(String s) => Warn(Text(s, style: ts(size: 13, color: C.red)));
Widget noteText(String s) => Note2(Text(s, style: ts(size: 13, color: C.mute)));

// ------------------------------------------------------------------ buttons and pills

class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool pri, sm, full;
  const Btn(this.label, {super.key, this.onTap, this.pri = false, this.sm = false, this.full = false});
  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final r = BorderRadius.circular(sm ? 8 : 10);
    final priFg = C.isDark ? const Color(0xFF042F2E) : Colors.white;
    final btn = Opacity(
      opacity: on ? 1 : .5,
      child: Material(
        color: pri ? C.acc : C.card,
        shape: RoundedRectangleBorder(borderRadius: r, side: BorderSide(color: pri ? C.acc : C.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: sm ? 32 : 42),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: sm ? 12 : 16, vertical: sm ? 4 : 9),
              child: Center(widthFactor: 1, child: Text(label, textAlign: TextAlign.center, style: ts(size: sm ? 12.5 : 14, w: w6, color: pri ? priFg : C.ink))),
            ),
          ),
        ),
      ),
    );
    return full ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color bg, fg;
  final VoidCallback? onTap;
  final double size;
  Pill(this.text, {super.key, Color? bg, Color? fg, this.onTap, this.size = 12}) : bg = bg ?? C.soft, fg = fg ?? C.mute;
  @override
  Widget build(BuildContext context) {
    final w = Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2), decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)), child: Text(text, style: ts(size: size, w: w5, color: fg)));
    return onTap == null ? w : GestureDetector(onTap: onTap, child: w);
  }
}

/// Status pill: Waiting, Consulted, Billed or plain.
class St extends StatelessWidget {
  final String text;
  final String kind;
  const St(this.text, {super.key, this.kind = ''});
  @override
  Widget build(BuildContext context) {
    switch (kind.isEmpty ? text : kind) {
      case 'Waiting':
        return Pill(text, bg: C.ambl, fg: C.amb);
      case 'Consulted':
        return Pill(text, bg: C.bluel, fg: C.blue);
      case 'Billed':
        return Pill(text, bg: C.accl, fg: C.acc);
    }
    return Pill(text);
  }
}

class Inc extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const Inc(this.text, {super.key, this.onTap});
  @override
  Widget build(BuildContext context) => Pill(text, bg: C.ambl, fg: C.amb, onTap: onTap, size: 11);
}

class AlgPill extends StatelessWidget {
  final String text;
  final double size;
  const AlgPill(this.text, {super.key, this.size = 13});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: C.redl, borderRadius: BorderRadius.circular(8)), child: Text(text, style: ts(size: size, w: w6, color: C.red)));
}

class Vc extends StatelessWidget {
  final String text;
  final bool bad;
  const Vc(this.text, {super.key, this.bad = false});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(color: bad ? C.redl : C.soft, borderRadius: BorderRadius.circular(8)), child: Text(text, style: ts(size: 12, w: bad ? w6 : FontWeight.w400, color: bad ? C.red : C.ink)));
}

/// Little "dispensary / external" tag button.
class SrcTag extends StatelessWidget {
  final String src; // int | ext
  final VoidCallback? onTap;
  final String? label;
  const SrcTag(this.src, {super.key, this.onTap, this.label});
  @override
  Widget build(BuildContext context) {
    final i = src == 'int';
    final w = Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2), decoration: BoxDecoration(color: i ? C.accl : const Color(0xFFF0F0EF), borderRadius: BorderRadius.circular(6)), child: Text(label ?? (i ? 'Dispensary' : 'External'), style: ts(size: 11, w: w6, color: i ? C.acc : C.mute)));
    return onTap == null ? w : GestureDetector(onTap: onTap, child: w);
  }
}

// ------------------------------------------------------------------ segmented control, chips

class Seg extends StatelessWidget {
  final List<List<String>> items; // [key, label]
  final String value;
  final ValueChanged<String> onChanged;
  final Set<String> disabled;
  const Seg({super.key, required this.items, required this.value, required this.onChanged, this.disabled = const {}});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: C.soft, borderRadius: BorderRadius.circular(10)),
        child: Wrap(runSpacing: 2, children: [
          for (final it in items)
            Opacity(
              opacity: disabled.contains(it[0]) ? .5 : 1,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: disabled.contains(it[0]) ? null : () => onChanged(it[0]),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(color: value == it[0] ? C.card : Colors.transparent, borderRadius: BorderRadius.circular(8), boxShadow: value == it[0] ? const [BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1))] : null),
                  child: Text(it[1], style: ts(size: 13, w: w6, color: value == it[0] ? C.ink : C.mute)),
                ),
              ),
            ),
        ]),
      );
}

class TagChip extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  const TagChip(this.label, {super.key, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
          decoration: BoxDecoration(color: on ? C.ink : C.card, borderRadius: BorderRadius.circular(99), border: Border.all(color: on ? C.ink : C.line)),
          child: Text(label, style: ts(size: 13, w: w5, color: on ? C.bg : C.ink)),
        ),
      );
}

class Chips extends StatelessWidget {
  final List<Widget> children;
  const Chips(this.children, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: children);
}

class CheckRow extends StatelessWidget {
  final bool value;
  final String label;
  final ValueChanged<bool>? onChanged;
  final Widget? trailing;
  final double size;
  const CheckRow({super.key, required this.value, required this.label, this.onChanged, this.trailing, this.size = 13});
  @override
  Widget build(BuildContext context) {
    final on = onChanged != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: on ? () => onChanged!(!value) : null,
      child: Opacity(
        opacity: on ? 1 : .6,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(color: value ? C.ink : C.card, borderRadius: BorderRadius.circular(4), border: Border.all(color: value ? C.ink : const Color(0xFFC9C9C5), width: 1.5)),
              child: value ? Icon(Icons.check, size: 13, color: C.bg) : null,
            ),
            const HGap(8),
            Expanded(child: Text(label, style: ts(size: size, color: C.ink))),
            if (trailing != null) trailing!,
          ]),
        ),
      ),
    );
  }
}

/// Green tick list item used by the PHC checklist.
class TickRow extends StatelessWidget {
  final String label;
  final bool ok;
  const TickRow(this.label, this.ok, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(shape: BoxShape.circle, color: ok ? C.acc : Colors.transparent, border: Border.all(color: ok ? C.acc : const Color(0xFFD4D4D0), width: 1.5)),
            child: ok ? Icon(Icons.check, size: 10, color: C.bg) : null,
          ),
          const HGap(9),
          Expanded(child: Text(label, style: ts(size: 13, color: ok ? C.ink : C.mute))),
        ]),
      );
}

class ProgressBar extends StatelessWidget {
  final double frac;
  const ProgressBar(this.frac, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        height: 4,
        margin: const EdgeInsets.only(top: 6, bottom: 10),
        decoration: BoxDecoration(color: const Color(0xFFEFEFED), borderRadius: BorderRadius.circular(4)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: frac.clamp(0.0, 1.0).toDouble(), child: Container(decoration: BoxDecoration(color: C.acc, borderRadius: BorderRadius.circular(4)))),
      );
}

/// Label on the left, value on the right.
class Tot extends StatelessWidget {
  final String label;
  final String value;
  final bool big;
  final Color? color;
  final bool boldValue;
  final Widget? labelWidget;
  const Tot(this.label, this.value, {super.key, this.big = false, this.color, this.boldValue = false, this.labelWidget});
  @override
  Widget build(BuildContext context) {
    final st = ts(size: big ? 20 : 14, w: big || boldValue ? w6 : FontWeight.w400, color: color ?? C.ink);
    return Container(
      margin: EdgeInsets.only(top: big ? 8 : 0),
      padding: EdgeInsets.only(top: big ? 12 : 6, bottom: 6),
      decoration: big ? BoxDecoration(border: Border(top: BorderSide(color: C.ink))) : null,
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Flexible(child: labelWidget ?? Text(label, style: st)),
        const HGap(8),
        Text(value, style: st),
      ]),
    );
  }
}

class Divider1 extends StatelessWidget {
  const Divider1({super.key});
  @override
  Widget build(BuildContext context) => Divider(height: 1, thickness: 1, color: C.line);
}

/// One list line with a top border (like .li).
class LineItem extends StatelessWidget {
  final Widget child;
  final bool first;
  const LineItem({super.key, required this.child, this.first = false});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: first ? null : BoxDecoration(border: Border(top: BorderSide(color: C.line))),
        child: child,
      );
}

// ------------------------------------------------------------------ responsive columns

class ColW {
  final Widget child;
  final double flex;
  final double? fixed;
  const ColW(this.child, {this.flex = 1, this.fixed});
}

class Cols extends StatelessWidget {
  final List<ColW> cols;
  final double gap;
  final double breakpoint;
  final CrossAxisAlignment align;
  const Cols(this.cols, {super.key, this.gap = 16, this.breakpoint = 700, this.align = CrossAxisAlignment.start});

  /// Equal columns.
  factory Cols.even(List<Widget> children, {Key? key, double gap = 16, double breakpoint = 700}) => Cols([for (final c in children) ColW(c)], key: key, gap: gap, breakpoint: breakpoint);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, cons) {
        final narrow = cons.maxWidth < breakpoint;
        if (narrow) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < cols.length; i++) ...[if (i > 0) SizedBox(height: gap), cols[i].child],
          ]);
        }
        return Row(crossAxisAlignment: align, children: [
          for (var i = 0; i < cols.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            if (cols[i].fixed != null) SizedBox(width: cols[i].fixed, child: cols[i].child) else Expanded(flex: (cols[i].flex * 100).round(), child: cols[i].child),
          ],
        ]);
      });
}

/// Tiles in a row that wraps (4 across on wide screens, 2 on narrow).
class TileRow extends StatelessWidget {
  final List<Widget> tiles;
  const TileRow(this.tiles, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (ctx, cons) {
        final per = cons.maxWidth < 700 ? 2 : tiles.length;
        final w = (cons.maxWidth - 16 * (per - 1)) / per;
        return Wrap(spacing: 16, runSpacing: 16, children: [for (final t in tiles) SizedBox(width: w, child: t)]);
      });
}

// ------------------------------------------------------------------ tables

class TCol {
  final String label;
  final double flex;
  final bool right;
  final double? width;
  const TCol(this.label, {this.flex = 1, this.right = false, this.width});
}

class TRow {
  final List<Object> cells; // String or Widget
  final VoidCallback? onTap;
  const TRow(this.cells, {this.onTap});
}

class AppTable extends StatelessWidget {
  final List<TCol> cols;
  final List<TRow> rows;
  final double minWidth;
  final bool dense;
  final bool noHeader;
  const AppTable({super.key, required this.cols, required this.rows, this.minWidth = 560, this.dense = false, this.noHeader = false});

  Widget _cell(TCol c, Object o) {
    final w = o is Widget ? o : Text(o.toString(), style: ts(size: dense ? 13 : 14));
    final a = Align(alignment: c.right ? Alignment.centerRight : Alignment.centerLeft, child: w);
    if (c.width != null) return SizedBox(width: c.width, child: a);
    return Expanded(flex: (c.flex * 10).round(), child: a);
  }

  @override
  Widget build(BuildContext context) {
    final pv = dense ? 8.0 : 12.0;
    Widget body(double w) => SizedBox(
          width: w,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!noHeader)
              Container(
                padding: EdgeInsets.symmetric(vertical: pv, horizontal: 6),
                decoration: BoxDecoration(border: Border(bottom: BorderSide(color: C.line))),
                child: Row(children: [
                  for (final c in cols)
                    c.width != null
                        ? SizedBox(width: c.width, child: Text(c.label.toUpperCase(), textAlign: c.right ? TextAlign.right : TextAlign.left, style: ts(size: 11, w: w6, color: C.faint, ls: .6)))
                        : Expanded(flex: (c.flex * 10).round(), child: Text(c.label.toUpperCase(), textAlign: c.right ? TextAlign.right : TextAlign.left, style: ts(size: 11, w: w6, color: C.faint, ls: .6))),
                ]),
              ),
            for (var i = 0; i < rows.length; i++)
              InkWell(
                onTap: rows[i].onTap,
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: pv, horizontal: 6),
                  decoration: BoxDecoration(border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: C.line))),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    for (var j = 0; j < cols.length; j++) _cell(cols[j], j < rows[i].cells.length ? rows[i].cells[j] : ''),
                  ]),
                ),
              ),
          ]),
        );
    return LayoutBuilder(builder: (ctx, cons) {
      if (cons.maxWidth < minWidth) {
        return SingleChildScrollView(scrollDirection: Axis.horizontal, child: body(minWidth));
      }
      return body(cons.maxWidth);
    });
  }
}

// ------------------------------------------------------------------ text fields

InputDecoration fieldDeco({String? hint, bool enabled = true, Widget? suffix, bool dense = false}) {
  final r = BorderRadius.circular(9);
  OutlineInputBorder b(Color c) => OutlineInputBorder(borderRadius: r, borderSide: BorderSide(color: c));
  return InputDecoration(
    isDense: true,
    hintText: hint,
    hintStyle: ts(size: dense ? 13 : 14, color: C.faint),
    filled: true,
    fillColor: enabled ? C.card : C.soft,
    contentPadding: EdgeInsets.symmetric(horizontal: dense ? 8 : 11, vertical: dense ? 8 : 11),
    border: b(C.line),
    enabledBorder: b(C.line),
    disabledBorder: b(C.line),
    focusedBorder: OutlineInputBorder(borderRadius: r, borderSide: BorderSide(color: C.acc, width: 1.5)),
    suffixIcon: suffix,
    suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
  );
}

/// A text field that owns the controller you give it.
class Field extends StatelessWidget {
  final TextEditingController c;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboard;
  final bool enabled;
  final int lines;
  final List<TextInputFormatter>? formatters;
  final bool dense;
  final VoidCallback? onSubmit;
  final bool obscure;
  const Field(this.c, {super.key, this.hint, this.onChanged, this.keyboard, this.enabled = true, this.lines = 1, this.formatters, this.dense = false, this.onSubmit, this.obscure = false});
  @override
  Widget build(BuildContext context) => TextField(
        controller: c,
        enabled: enabled,
        onChanged: onChanged,
        keyboardType: lines > 1 ? TextInputType.multiline : keyboard,
        minLines: lines,
        maxLines: lines > 1 ? lines + 4 : 1,
        inputFormatters: formatters,
        obscureText: obscure,
        style: ts(size: dense ? 13 : 14),
        decoration: fieldDeco(hint: hint, enabled: enabled, dense: dense),
        onSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
      );
}

const TextInputType kNumKb = TextInputType.numberWithOptions(decimal: true);
final List<TextInputFormatter> kNumFmt = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))];
final List<TextInputFormatter> kIntFmt = [FilteringTextInputFormatter.digitsOnly];

/// A text field bound to a string value in the data. Keeps its own controller.
class BField extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;
  final String? hint;
  final TextInputType? keyboard;
  final bool enabled;
  final int lines;
  final List<TextInputFormatter>? formatters;
  final bool dense;
  const BField({super.key, required this.value, required this.onChanged, this.hint, this.keyboard, this.enabled = true, this.lines = 1, this.formatters, this.dense = false});
  @override
  State<BField> createState() => _BFieldState();
}

class _BFieldState extends State<BField> {
  late final TextEditingController _c = TextEditingController(text: widget.value);
  @override
  void didUpdateWidget(BField old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text && widget.value != old.value) _c.text = widget.value;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Field(_c, hint: widget.hint, onChanged: widget.onChanged, keyboard: widget.keyboard, enabled: widget.enabled, lines: widget.lines, formatters: widget.formatters, dense: widget.dense);
}

/// A number field bound to a nullable double.
class BNum extends StatefulWidget {
  final double? value;
  final ValueChanged<double?> onChanged;
  final bool enabled;
  final String? hint;
  final bool dense;
  const BNum({super.key, required this.value, required this.onChanged, this.enabled = true, this.hint, this.dense = false});
  @override
  State<BNum> createState() => _BNumState();
}

class _BNumState extends State<BNum> {
  late final TextEditingController _c = TextEditingController(text: fmtNum(widget.value));
  @override
  void didUpdateWidget(BNum old) {
    super.didUpdateWidget(old);
    if (parseDouble(_c.text) != widget.value) _c.text = fmtNum(widget.value);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Field(_c, keyboard: kNumKb, formatters: kNumFmt, enabled: widget.enabled, hint: widget.hint, dense: widget.dense, onChanged: (v) => widget.onChanged(parseDouble(v)));
}

/// Keeps a set of controllers for a form and disposes them.
mixin FormCtls<T extends StatefulWidget> on State<T> {
  final Map<String, TextEditingController> _ctls = {};
  TextEditingController ctl(String k, [String init = '']) => _ctls.putIfAbsent(k, () => TextEditingController(text: init));
  String val(String k) => (_ctls[k]?.text ?? '').trim();
  void clearCtl(Iterable<String> keys) {
    for (final k in keys) {
      _ctls[k]?.clear();
    }
  }

  void disposeCtls() {
    for (final c in _ctls.values) {
      c.dispose();
    }
    _ctls.clear();
  }
}

// ------------------------------------------------------------------ dropdown

class Drop extends StatelessWidget {
  final String value;
  final List<String> items;
  final List<String>? labels;
  final ValueChanged<String> onChanged;
  final bool enabled;
  final bool dense;
  const Drop({super.key, required this.value, required this.items, required this.onChanged, this.labels, this.enabled = true, this.dense = false});
  @override
  Widget build(BuildContext context) => Container(
        height: dense ? 34 : 42,
        padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 11),
        decoration: BoxDecoration(color: enabled ? C.card : C.soft, borderRadius: BorderRadius.circular(9), border: Border.all(color: C.line)),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: items.contains(value) ? value : null,
            isExpanded: true,
            icon: Icon(Icons.keyboard_arrow_down, size: 18, color: C.mute),
            style: ts(size: dense ? 13 : 14),
            dropdownColor: C.card,
            onChanged: enabled
                ? (v) {
                    if (v != null) onChanged(v);
                  }
                : null,
            items: [
              for (var i = 0; i < items.length; i++)
                DropdownMenuItem<String>(
                  value: items[i],
                  child: Text(labels != null && i < labels!.length ? labels![i] : (items[i].isEmpty ? '-' : items[i]), overflow: TextOverflow.ellipsis, style: ts(size: dense ? 13 : 14)),
                ),
            ],
          ),
        ),
      );
}

// ------------------------------------------------------------------ date, time, month pickers

class _PickBox extends StatelessWidget {
  final String text;
  final String hint;
  final IconData icon;
  final VoidCallback? onTap;
  final bool dense;
  const _PickBox({required this.text, required this.hint, required this.icon, this.onTap, this.dense = false});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: dense ? 34 : 42,
          padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 11),
          decoration: BoxDecoration(color: onTap == null ? C.soft : C.card, borderRadius: BorderRadius.circular(9), border: Border.all(color: C.line)),
          child: Row(children: [
            Expanded(child: Text(text.isEmpty ? hint : text, overflow: TextOverflow.ellipsis, style: ts(size: dense ? 13 : 14, color: text.isEmpty ? C.faint : C.ink))),
            Icon(icon, size: 16, color: C.mute),
          ]),
        ),
      );
}

class DateField extends StatelessWidget {
  final String value; // yyyy-MM-dd or ''
  final ValueChanged<String> onChanged;
  final String hint;
  final bool enabled;
  final bool dense;
  const DateField({super.key, required this.value, required this.onChanged, this.hint = 'Pick a date', this.enabled = true, this.dense = false});
  @override
  Widget build(BuildContext context) => _PickBox(
        text: value,
        hint: hint,
        icon: Icons.calendar_today_outlined,
        dense: dense,
        onTap: !enabled
            ? null
            : () async {
                DateTime init = DateTime.now();
                try {
                  if (value.isNotEmpty) init = DateTime.parse(value);
                } catch (_) {}
                final d = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(2000), lastDate: DateTime(2100));
                if (d != null) onChanged(fmtDate(d));
              },
      );
}

class TimeField extends StatelessWidget {
  final String value; // HH:mm
  final ValueChanged<String> onChanged;
  const TimeField({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => _PickBox(
        text: value,
        hint: 'Pick a time',
        icon: Icons.schedule,
        onTap: () async {
          var init = TimeOfDay.now();
          final x = value.split(':');
          if (x.length == 2) {
            init = TimeOfDay(hour: int.tryParse(x[0]) ?? 18, minute: int.tryParse(x[1]) ?? 0);
          }
          final t = await showTimePicker(context: context, initialTime: init);
          if (t != null) onChanged('${two(t.hour)}:${two(t.minute)}');
        },
      );
}

class MonthField extends StatelessWidget {
  final String value; // yyyy-MM or ''
  final ValueChanged<String> onChanged;
  const MonthField({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => _PickBox(
        text: value,
        hint: 'Pick a month',
        icon: Icons.calendar_month_outlined,
        onTap: () async {
          final r = await showDialog<String>(context: context, builder: (c) => _MonthDialog(initial: value));
          if (r != null) onChanged(r);
        },
      );
}

class _MonthDialog extends StatefulWidget {
  final String initial;
  const _MonthDialog({required this.initial});
  @override
  State<_MonthDialog> createState() => _MonthDialogState();
}

class _MonthDialogState extends State<_MonthDialog> {
  late int year;
  @override
  void initState() {
    super.initState();
    year = int.tryParse(widget.initial.length >= 4 ? widget.initial.substring(0, 4) : '') ?? DateTime.now().year;
  }

  @override
  Widget build(BuildContext context) {
    const names = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return Dialog(
      backgroundColor: C.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Btn('←', sm: true, onTap: () => setState(() => year--)),
              Text('$year', style: ts(size: 16, w: w6)),
              Btn('→', sm: true, onTap: () => setState(() => year++)),
            ]),
            const VGap(14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < 12; i++)
                SizedBox(
                  width: 64,
                  child: Btn(names[i], sm: true, pri: widget.initial == '$year-${two(i + 1)}', onTap: () => Navigator.of(context).pop('$year-${two(i + 1)}')),
                ),
            ]),
            const VGap(12),
            Btn('Clear', sm: true, onTap: () => Navigator.of(context).pop('')),
          ]),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ popovers (info icons, bell)

Future<void> showAnchoredPopover(BuildContext anchor, {required Widget child, double width = 300, bool alignRight = false, double estHeight = 200}) {
  final box = anchor.findRenderObject() as RenderBox?;
  final screen = MediaQuery.of(anchor).size;
  Offset pos = Offset(screen.width / 2 - 20, screen.height / 3);
  Size size = const Size(17, 17);
  if (box != null && box.hasSize) {
    pos = box.localToGlobal(Offset.zero);
    size = box.size;
  }
  final w = width > screen.width - 16 ? screen.width - 16 : width;
  double left = alignRight ? pos.dx + size.width - w : pos.dx - 20;
  if (left > screen.width - w - 8) left = screen.width - w - 8;
  if (left < 8) left = 8;
  final below = pos.dy + size.height + 8;
  final flip = below + estHeight > screen.height;
  return showGeneralDialog<void>(
    context: anchor,
    barrierDismissible: true,
    barrierLabel: 'Close',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 90),
    pageBuilder: (ctx, a1, a2) => Stack(children: [
      Positioned(
        left: left,
        top: flip ? null : below,
        bottom: flip ? (screen.height - pos.dy + 8).clamp(8.0, screen.height).toDouble() : null,
        width: w,
        child: Material(
          color: Colors.white,
          elevation: 8,
          shadowColor: const Color(0x33000000),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: C.line)),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: (screen.height * .7).clamp(120.0, 600.0).toDouble()),
            child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 14), child: child),
          ),
        ),
      ),
    ]),
  );
}

class InfoIcon extends StatelessWidget {
  final String k;
  const InfoIcon(this.k, {super.key});
  @override
  Widget build(BuildContext context) {
    final x = kInfo[k];
    final r = x?.r ?? false;
    return Builder(
      builder: (ctx) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: x == null ? null : () => showInfo(ctx, k),
        child: Container(
          width: 17,
          height: 17,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, color: r ? C.accl : Colors.transparent, border: Border.all(color: r ? const Color(0xFFA9D6CF) : const Color(0xFFCFCFCB))),
          child: Text('i', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, fontStyle: FontStyle.italic, fontFamily: 'serif', color: r ? C.acc : C.faint, height: 1.1)),
        ),
      ),
    );
  }
}

void showInfo(BuildContext anchor, String k) {
  final x = kInfo[k];
  if (x == null) return;
  final pack = app.modMat ? kPackMat[k] : null;
  Widget tag(String t) => Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: x.r ? C.accl : C.soft, borderRadius: BorderRadius.circular(99)), child: Text(t, style: ts(size: 11, w: w6, color: x.r ? C.acc : C.mute)));
  showAnchoredPopover(
    anchor,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(x.t, style: ts(size: 13.5, w: w65)),
      const VGap(4),
      Text(x.b, style: ts(size: 13, color: const Color(0xFF3F3F46), height: 1.5)),
      if (pack != null) ...[
        const VGap(8),
        Text.rich(TextSpan(children: [TextSpan(text: 'With maternity on: ', style: ts(size: 13, w: w65)), TextSpan(text: pack, style: ts(size: 13, color: const Color(0xFF3F3F46)))]), style: ts(size: 13, height: 1.5)),
      ],
      const VGap(8),
      Wrap(spacing: 6, runSpacing: 6, children: [for (final a in x.a) tag(a), tag(x.r ? 'Expected by authority' : 'Tip')]),
    ]),
  );
}

// ------------------------------------------------------------------ dialogs

Future<T?> showBox<T>(BuildContext context, Widget Function(BuildContext) builder, {double maxWidth = 640}) {
  return showDialog<T>(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: C.card,
      insetPadding: const EdgeInsets.all(14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: MediaQuery.of(c).size.height * .92), child: builder(c)),
    ),
  );
}

Future<bool> confirmBox(BuildContext context, String title, String body, {String yes = 'Yes', String no = 'Cancel'}) async {
  final r = await showBox<bool>(
    context,
    (c) => Padding(
      padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: ts(size: 16, w: w65)),
        const VGap(8),
        Text(body, style: ts(color: C.mute)),
        const VGap(16),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [Btn(no, onTap: () => Navigator.of(c).pop(false)), const HGap(10), Btn(yes, pri: true, onTap: () => Navigator.of(c).pop(true))]),
      ]),
    ),
    maxWidth: 420,
  );
  return r == true;
}

// ------------------------------------------------------------------ bar rows

class BarRows extends StatelessWidget {
  final List<List<Object>> rows; // [label, number]
  final String Function(num) fmt;
  const BarRows(this.rows, {super.key, this.fmt = _plain});
  static String _plain(num v) => fmtNum(v);
  @override
  Widget build(BuildContext context) {
    var mx = 1.0;
    for (final r in rows) {
      final v = (r[1] as num).toDouble();
      if (v > mx) mx = v;
    }
    return Column(children: [
      for (final r in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            SizedBox(width: 120, child: Text(r[0].toString(), overflow: TextOverflow.ellipsis, style: ts(size: 13))),
            Expanded(
              child: Container(
                height: 8,
                decoration: BoxDecoration(color: const Color(0xFFF0F0EE), borderRadius: BorderRadius.circular(4)),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(widthFactor: ((r[1] as num).toDouble() / mx).clamp(0.0, 1.0).toDouble(), child: Container(decoration: BoxDecoration(color: C.acc, borderRadius: BorderRadius.circular(4)))),
              ),
            ),
            SizedBox(width: 86, child: Text(fmt(r[1] as num), textAlign: TextAlign.right, style: ts(size: 13, w: w6))),
          ]),
        ),
    ]);
  }
}
