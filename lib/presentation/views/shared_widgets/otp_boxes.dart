import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class OtpBoxes extends StatefulWidget {
  const OtpBoxes({super.key, required this.controller, this.error});

  final TextEditingController controller;
  final String? error;

  @override
  State<OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<OtpBoxes> {
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Stack(
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([widget.controller, _focusNode]),
              builder: (context, _) {
                final code = widget.controller.text;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (i) {
                    final active =
                        _focusNode.hasFocus && i == code.length.clamp(0, 5);
                    return Container(
                      width: screenWidth * 0.11,
                      height: screenWidth * 0.13,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          width: active ? 2 : 1,
                          color: widget.error != null
                              ? scheme.error
                              : active
                              ? scheme.onSurface
                              : scheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        i < code.length ? code[i] : '',
                        style: TextStyle(
                          fontSize: screenWidth * 0.055,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  showCursor: false,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (widget.error != null) ...[
          const SizedBox(height: 8),
          Text(
            widget.error!,
            textAlign: TextAlign.center,
            style: TextStyle(color: scheme.error, fontSize: 12),
          ),
        ],
      ],
    );
  }
}