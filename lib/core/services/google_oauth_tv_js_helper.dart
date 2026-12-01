import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

abstract final class GoogleOAuthTvJsHelper {
  static const String _tvFocusStyleScript = '''
    (function() {
      if (!document.getElementById('zikirce-tv-focus-style')) {
        var st = document.createElement('style');
        st.id = 'zikirce-tv-focus-style';
        st.innerHTML = '*:focus { outline: 3px solid #D4AF37 !important; outline-offset: 2px !important; }';
        document.head.appendChild(st);
      }
    })();
  ''';

  static const String _clickNextOrApproveScript = '''
    (function() {
      var checkboxes = document.querySelectorAll('input[type="checkbox"]');
      for (var c = 0; c < checkboxes.length; c++) {
        if (!checkboxes[c].checked) checkboxes[c].click();
      }
      var prioritySelectors = [
        '#identifierNext button', '#passwordNext button',
        '#submit_approve_access button', '#submit_approve_access',
        '[data-identifier]', 'button[type="submit"]'
      ];
      for (var i = 0; i < prioritySelectors.length; i++) {
        var el = document.querySelector(prioritySelectors[i]);
        if (el) {
          var r = el.getBoundingClientRect();
          if (r.width > 10 && r.height > 10) { el.click(); return; }
        }
      }
      var buttons = Array.from(document.querySelectorAll('button, [role="button"], input[type="submit"]'));
      var keywords = ['ileri', 'next', 'devam', 'continue', 'izin ver', 'allow', 'onayla', 'kabul', 'seç'];
      for (var k = 0; k < keywords.length; k++) {
        for (var b = 0; b < buttons.length; b++) {
          var txt = (buttons[b].innerText || buttons[b].value || '').toLowerCase().trim();
          var rect = buttons[b].getBoundingClientRect();
          if (rect.width > 10 && rect.height > 10 && txt.includes(keywords[k])) {
            buttons[b].click();
            return;
          }
        }
      }
    })();
  ''';

  static String _createInjectInputScript(String encodedText) => '''
    (function() {
      var val = $encodedText;
      var selectors = [
        'input[type="email"]:not([type="hidden"])',
        'input[type="password"]:not([type="hidden"])',
        'input[name="identifier"]', 'input[name="Passwd"]',
        'input[type="tel"]:not([type="hidden"])',
        'input[type="text"]:not([type="hidden"])',
        'input:not([type="hidden"]):not([type="checkbox"]):not([type="radio"])'
      ];
      var target = null;
      for (var i = 0; i < selectors.length; i++) {
        var list = document.querySelectorAll(selectors[i]);
        for (var j = 0; j < list.length; j++) {
          var el = list[j];
          var rect = el.getBoundingClientRect();
          if (rect.width > 10 && rect.height > 10 && !el.disabled) {
            target = el; break;
          }
        }
        if (target) break;
      }
      if (target) {
        target.focus();
        var nativeSetter = Object.getOwnPropertyDescriptor(window.HTMLInputElement.prototype, 'value').set;
        if (nativeSetter) { nativeSetter.call(target, val); } else { target.value = val; }
        target.dispatchEvent(new Event('input', { bubbles: true }));
        target.dispatchEvent(new Event('change', { bubbles: true }));
        setTimeout(function() {
          var nextBtn = document.querySelector('#identifierNext button, #identifierNext, #passwordNext button, #passwordNext, button[type="submit"]');
          if (nextBtn) { nextBtn.click(); }
          else {
            var buttons = Array.from(document.querySelectorAll('button, [role="button"]'));
            for (var k = 0; k < buttons.length; k++) {
              var txt = (buttons[k].innerText || '').toLowerCase();
              if (txt.includes('ileri') || txt.includes('next') || txt.includes('devam') || txt.includes('giriş') || txt.includes('sign in')) {
                buttons[k].click(); break;
              }
            }
          }
        }, 220);
      }
    })();
  ''';

  static Future<void> enhanceForTvRemote(WebViewController? controller) async {
    if (controller == null) return;
    try {
      await controller.runJavaScript(_tvFocusStyleScript);
    } catch (e) {
      debugPrint('[google_oauth_tv_js_helper.dart] suppressed error: $e');
    }
  }

  static Future<void> injectInputAndSubmit(
    WebViewController? controller,
    String text,
  ) async {
    if (controller == null || text.trim().isEmpty) return;
    try {
      await controller.runJavaScript(
        _createInjectInputScript(jsonEncode(text.trim())),
      );
    } catch (e) {
      debugPrint('[google_oauth_tv_js_helper.dart] suppressed error: $e');
    }
  }

  static Future<void> clickNextOrApprove(WebViewController? controller) async {
    if (controller == null) return;
    try {
      await controller.runJavaScript(_clickNextOrApproveScript);
    } catch (e) {
      debugPrint('[google_oauth_tv_js_helper.dart] suppressed error: $e');
    }
  }

  static Future<void> scrollDown(WebViewController? controller) async {
    if (controller == null) return;
    try {
      await controller.runJavaScript(
        'window.scrollBy({ top: 280, behavior: "smooth" });',
      );
    } catch (e) {
      debugPrint('[google_oauth_tv_js_helper.dart] suppressed error: $e');
    }
  }
}
