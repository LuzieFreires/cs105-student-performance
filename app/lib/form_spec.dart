import 'package:flutter/material.dart';

/// Definitions of every input on the form. Allowed values and ranges match the dataset's
/// data dictionary (data/student.txt) and the API's validation (api/main.py).

class Choice {
  const Choice(this.value, this.label);
  final Object value; // what is sent to the API (String or int)
  final String label; // what the user sees
}

abstract class FieldSpec {
  const FieldSpec(this.id, this.label, {this.help});
  final String id; // API field name
  final String label;
  final String? help;
}

class ChoiceSpec extends FieldSpec {
  const ChoiceSpec(super.id, super.label, this.options, {super.help});
  final List<Choice> options;
}

class NumberSpec extends FieldSpec {
  const NumberSpec(super.id, super.label, this.min, this.max, {super.help});
  final int min;
  final int max;
}

class FormSection {
  const FormSection(this.title, this.icon, this.fields);
  final String title;
  final IconData icon;
  final List<FieldSpec> fields;
}

const _yesNo = [Choice('yes', 'Yes'), Choice('no', 'No')];
const _education = [
  Choice(0, 'None'),
  Choice(1, 'Primary (up to 4th grade)'),
  Choice(2, '5th to 9th grade'),
  Choice(3, 'Secondary'),
  Choice(4, 'Higher education'),
];
const _jobs = [
  Choice('teacher', 'Teacher'),
  Choice('health', 'Health care'),
  Choice('services', 'Civil services (admin, police…)'),
  Choice('at_home', 'At home'),
  Choice('other', 'Other'),
];

List<Choice> _scale(String low, String high) => [
      Choice(1, '1 – $low'),
      const Choice(2, '2'),
      const Choice(3, '3'),
      const Choice(4, '4'),
      Choice(5, '5 – $high'),
    ];

final List<FormSection> formSections = [
  FormSection('Student', Icons.person_outline, [
    const ChoiceSpec('school', 'School', [Choice('GP', 'Gabriel Pereira (GP)'), Choice('MS', 'Mousinho da Silveira (MS)')]),
    const ChoiceSpec('sex', 'Sex', [Choice('F', 'Female'), Choice('M', 'Male')]),
    const NumberSpec('age', 'Age (years)', 15, 22, help: '15 to 22'),
    const ChoiceSpec('address', 'Home address', [Choice('U', 'Urban'), Choice('R', 'Rural')]),
    const ChoiceSpec('reason', 'Reason for choosing this school', [
      Choice('home', 'Close to home'),
      Choice('reputation', 'School reputation'),
      Choice('course', 'Course preference'),
      Choice('other', 'Other'),
    ]),
    const ChoiceSpec('guardian', 'Guardian', [Choice('mother', 'Mother'), Choice('father', 'Father'), Choice('other', 'Other')]),
  ]),
  FormSection('Family', Icons.family_restroom, [
    const ChoiceSpec('famsize', 'Family size', [Choice('LE3', '3 or fewer'), Choice('GT3', 'More than 3')]),
    const ChoiceSpec('Pstatus', 'Parents', [Choice('T', 'Living together'), Choice('A', 'Living apart')]),
    const ChoiceSpec('Medu', "Mother's education", _education),
    const ChoiceSpec('Fedu', "Father's education", _education),
    const ChoiceSpec('Mjob', "Mother's job", _jobs),
    const ChoiceSpec('Fjob', "Father's job", _jobs),
    ChoiceSpec('famrel', 'Quality of family relationships', _scale('very bad', 'excellent')),
    const ChoiceSpec('famsup', 'Family educational support', _yesNo),
  ]),
  FormSection('School and study', Icons.school_outlined, [
    const ChoiceSpec('traveltime', 'Travel time to school', [
      Choice(1, 'Less than 15 min'),
      Choice(2, '15 to 30 min'),
      Choice(3, '30 min to 1 hour'),
      Choice(4, 'More than 1 hour'),
    ]),
    const ChoiceSpec('studytime', 'Weekly study time', [
      Choice(1, 'Less than 2 hours'),
      Choice(2, '2 to 5 hours'),
      Choice(3, '5 to 10 hours'),
      Choice(4, 'More than 10 hours'),
    ]),
    const NumberSpec('failures', 'Number of past class failures', 0, 4, help: '0 to 4 (use 4 for 4 or more)'),
    const NumberSpec('absences', 'Number of school absences', 0, 93, help: '0 to 93'),
    const ChoiceSpec('schoolsup', 'Extra educational support from school', _yesNo),
    const ChoiceSpec('paid', 'Extra paid classes in this subject', _yesNo),
    const ChoiceSpec('activities', 'Extra-curricular activities', _yesNo),
    const ChoiceSpec('nursery', 'Attended nursery school', _yesNo),
    const ChoiceSpec('higher', 'Wants to take higher education', _yesNo),
    const ChoiceSpec('internet', 'Internet access at home', _yesNo),
  ]),
  FormSection('Lifestyle and health', Icons.self_improvement, [
    const ChoiceSpec('romantic', 'In a romantic relationship', _yesNo),
    ChoiceSpec('freetime', 'Free time after school', _scale('very low', 'very high')),
    ChoiceSpec('goout', 'Going out with friends', _scale('very low', 'very high')),
    ChoiceSpec('Dalc', 'Workday alcohol consumption', _scale('very low', 'very high')),
    ChoiceSpec('Walc', 'Weekend alcohol consumption', _scale('very low', 'very high')),
    ChoiceSpec('health', 'Current health status', _scale('very bad', 'very good')),
  ]),
];

/// Looks up the readable label of a value, e.g. ('school', 'MS') -> 'Mousinho da Silveira (MS)'.
String labelFor(String fieldId, Object? value) {
  for (final section in formSections) {
    for (final f in section.fields) {
      if (f.id == fieldId && f is ChoiceSpec) {
        for (final c in f.options) {
          if ('${c.value}' == '$value') return c.label;
        }
      }
    }
  }
  return '$value';
}

/// Example students for the demo (checked against the API: about 16% and 80% risk of failing).
const Map<String, Object> lowRiskExample = {
  'school': 'GP', 'sex': 'F', 'age': 16, 'address': 'U', 'famsize': 'GT3', 'Pstatus': 'T',
  'Medu': 4, 'Fedu': 3, 'Mjob': 'teacher', 'Fjob': 'services', 'reason': 'reputation', 'guardian': 'mother',
  'traveltime': 1, 'studytime': 3, 'failures': 0, 'schoolsup': 'no', 'famsup': 'yes', 'paid': 'no',
  'activities': 'yes', 'nursery': 'yes', 'higher': 'yes', 'internet': 'yes', 'romantic': 'no',
  'famrel': 4, 'freetime': 3, 'goout': 2, 'Dalc': 1, 'Walc': 1, 'health': 4, 'absences': 2,
};

const Map<String, Object> highRiskExample = {
  'school': 'MS', 'sex': 'M', 'age': 18, 'address': 'R', 'famsize': 'GT3', 'Pstatus': 'T',
  'Medu': 1, 'Fedu': 1, 'Mjob': 'at_home', 'Fjob': 'other', 'reason': 'course', 'guardian': 'mother',
  'traveltime': 2, 'studytime': 1, 'failures': 2, 'schoolsup': 'no', 'famsup': 'no', 'paid': 'no',
  'activities': 'no', 'nursery': 'yes', 'higher': 'no', 'internet': 'no', 'romantic': 'no',
  'famrel': 4, 'freetime': 3, 'goout': 4, 'Dalc': 3, 'Walc': 4, 'health': 4, 'absences': 10,
};
