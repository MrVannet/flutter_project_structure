import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_color.dart';
import '../../../core/theme/app_font_size.dart';
import '../../../core/utils/extensions/context_extension.dart';
import '../../../core/utils/helpers/date_helper.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_images.dart';
import '../../../core/widgets/app_label.dart';
import '../../../core/widgets/loading_widget.dart';
import '../model/user_model.dart';
import '../viewmodel/user_info_view_model_cubit.dart';

/// The signed-in user's profile. Pull down to reload.
class UserInfoScreen extends StatelessWidget {
  const UserInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('user_info'))),
      body: SafeArea(
        child: BlocConsumer<UserInfoViewModelCubit, UserInfoViewModelState>(
          listener: (context, state) {
            if (state case UserInfoViewModelLoaded(:final reloadError?)) {
              context.showSnackBar(reloadError.description);
            }
          },
          builder: (context, state) => switch (state) {
            UserInfoViewModelLoading() => LoadingWidget(
              message: context.tr('loading'),
            ),
            UserInfoViewModelFailure(:final error) => _ErrorView(
              message: error.description,
            ),
            UserInfoViewModelLoaded(:final user) => RefreshIndicator(
              onRefresh: context.read<UserInfoViewModelCubit>().load,
              child: _UserView(user: user),
            ),
          },
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 16),
            AppLabel(
              text: message,
              fontSize: AppFontSizes.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            AppButton(
              text: context.tr('retry'),
              width: 200,
              onPressed: context.read<UserInfoViewModelCubit>().load,
            ),
          ],
        ),
      ),
    );
  }
}

class _UserView extends StatelessWidget {
  const _UserView({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final gender = switch (user.gender) {
      'male' => context.tr('gender_male'),
      'female' => context.tr('gender_female'),
      final other => other,
    };
    final birthDate = user.birthDate;
    return ListView(
      // Lets a short page be pulled down too.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(user: user),
                const SizedBox(height: 24),
                _Section(
                  title: context.tr('contact'),
                  rows: [
                    (Icons.email_outlined, 'email', user.email),
                    (Icons.phone_outlined, 'phone', user.phone),
                    (Icons.location_on_outlined, 'address', user.address),
                  ],
                ),
                _Section(
                  title: context.tr('personal'),
                  rows: [
                    (Icons.person_outline, 'gender', gender),
                    (Icons.numbers, 'age', user.age?.toString()),
                    (
                      Icons.cake_outlined,
                      'birth_date',
                      birthDate == null
                          ? null
                          : DateHelper.formatDate(birthDate),
                    ),
                    (Icons.bloodtype_outlined, 'blood_group', user.bloodGroup),
                    (
                      Icons.height,
                      'height',
                      _unit(context, 'unit_cm', user.height),
                    ),
                    (
                      Icons.monitor_weight_outlined,
                      'weight',
                      _unit(context, 'unit_kg', user.weight),
                    ),
                  ],
                ),
                _Section(
                  title: context.tr('work_education'),
                  rows: [
                    (Icons.business_outlined, 'company', user.companyName),
                    (Icons.work_outline, 'job_title', user.jobTitle),
                    (Icons.groups_outlined, 'department', user.department),
                    (Icons.school_outlined, 'university', user.university),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static String? _unit(BuildContext context, String key, num? value) =>
      value == null ? null : context.tr(key, args: {'n': '$value'});
}

class _Header extends StatelessWidget {
  const _Header({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    const noImage = Icon(Icons.person, size: 48, color: AppColors.grey);
    final image = user.image;
    final role = user.role;
    return Column(
      children: [
        ClipOval(
          child: ColoredBox(
            color: AppColors.background,
            child: SizedBox.square(
              dimension: 96,
              child: image == null
                  ? noImage
                  : AppImage.network(image, errorWidget: noImage),
            ),
          ),
        ),
        const SizedBox(height: 12),
        AppLabel(
          text: user.fullName,
          fontSize: AppFontSizes.titleLarge,
          fontWeight: FontWeight.bold,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        AppLabel(
          text: '@${user.username}',
          fontSize: AppFontSizes.body,
          textAlign: TextAlign.center,
        ),
        if (role != null) ...[
          const SizedBox(height: 8),
          Chip(label: Text(role)),
        ],
      ],
    );
  }
}

/// A titled card. Rows without a value are left out, and so is an empty card.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<(IconData icon, String labelKey, String? value)> rows;

  @override
  Widget build(BuildContext context) {
    final visible = [
      for (final (icon, labelKey, value) in rows)
        if (value != null)
          ListTile(
            leading: Icon(icon, color: AppColors.primary),
            title: Text(context.tr(labelKey)),
            subtitle: Text(value),
          ),
    ];
    if (visible.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        margin: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: AppLabel(
                text: title,
                fontSize: AppFontSizes.titleSmall,
                fontWeight: FontWeight.w600,
              ),
            ),
            ...visible,
          ],
        ),
      ),
    );
  }
}
