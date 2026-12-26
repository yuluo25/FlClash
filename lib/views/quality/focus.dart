import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/quality.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

typedef FocusTargets = ({String app, String service});

bool isQualityDomain(String domain) {
  if (domain.isEmpty) return true;
  if (domain.length > 253 || RegExp(r'^[0-9.]+$').hasMatch(domain)) {
    return false;
  }
  final valid = RegExp(r'^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$');
  return domain.split('.').every(valid.hasMatch);
}

class FocusForm extends StatefulWidget {
  const FocusForm({super.key, required this.options});

  final QualityOptions options;

  @override
  State<FocusForm> createState() => _FocusFormState();
}

class _FocusFormState extends State<FocusForm> {
  late final _app = TextEditingController(text: widget.options.app);
  late final _service = TextEditingController(text: widget.options.service);
  bool _invalid = false;

  @override
  void dispose() {
    _app.dispose();
    _service.dispose();
    super.dispose();
  }

  void _save() {
    final domain = _service.text.trim().toLowerCase().replaceFirst(
      RegExp(r'\.$'),
      '',
    );
    if (!isQualityDomain(domain)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop((app: _app.text.trim(), service: domain));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return FormPage(
      title: l.qualityFocus,
      onSave: _save,
      error: _invalid ? l.qualityBadDomain : null,
      children: [
        generateSection(
          items: [
            FormRow(
              title: l.app,
              trailing: FormRowTextField(
                controller: _app,
                hintText: 'org.example.app',
                textInputAction: TextInputAction.next,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
              ),
            ),
            FormRow(
              title: l.domain,
              invalid: _invalid,
              trailing: FormRowTextField(
                controller: _service,
                hintText: 'example.com',
                textInputAction: TextInputAction.done,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(254)],
                onFieldSubmitted: (_) => _save(),
                onChanged: (_) {
                  if (_invalid) setState(() => _invalid = false);
                },
              ),
            ),
          ],
        ),
        Text(l.qualityFocusHint, style: AppTextStyle.footnote.of(context)),
      ],
    );
  }
}
