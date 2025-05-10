/* final Map<String, List<Map<String, dynamic>>> moodQuestionBank = {
  'Anxiety': [
    {
      'question':
          'How often do you feel nervous or on edge in public settings?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you find it hard to relax during quiet moments?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do you avoid situations that make you anxious?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you worry excessively about everyday things?',
      'options': ['Not at all', 'A little', 'Quite a bit', 'Extremely'],
    },
    {
      'question': 'Does your mind race with thoughts at night?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you feel anxious without any clear reason?',
      'options': ['Never', 'Rarely', 'Frequently', 'Always'],
    },
    {
      'question':
          'Do you experience physical symptoms like sweating or shaking?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'How often do you seek reassurance from others?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do anxious thoughts interfere with your focus or sleep?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
  ],
  'Depression': [
    {
      'question': 'Have you lost interest in things you used to enjoy?',
      'options': ['Not at all', 'A little', 'Moderately', 'Extremely'],
    },
    {
      'question': 'Do you feel low or sad most of the day?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you struggle with low energy or fatigue?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you have trouble concentrating or making decisions?',
      'options': ['Not at all', 'Slightly', 'Quite a bit', 'Extremely'],
    },
    {
      'question': 'Do you feel worthless or like a burden?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Have your eating or sleeping habits changed drastically?',
      'options': ['No change', 'Somewhat', 'A lot', 'Completely'],
    },
    {
      'question': 'Do you cry unexpectedly or without reason?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do you withdraw from social interaction?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you feel like life is not worth living?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often'],
    },
  ],
  'Anger': [
    {
      'question': 'How often do you lose your temper over small issues?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you feel irritated more often than calm?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do people say you have a short fuse?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often'],
    },
    {
      'question':
          'Do you have physical reactions when angry (e.g., clenching)?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Have you ever broken things out of anger?',
      'options': ['Never', 'Once or twice', 'Sometimes', 'Frequently'],
    },
    {
      'question': 'Do you find it hard to forgive others?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
    {
      'question': 'Do you raise your voice when upset?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you regret how you express your anger?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do angry outbursts affect your relationships?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
  ],
  'Sleep Disturbance': [
    {
      'question': 'Do you struggle to fall asleep easily?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you wake up multiple times during the night?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question':
          'Do you wake up earlier than intended and can’t fall back asleep?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
    {
      'question': 'Do you feel unrested even after sleeping?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do sleep issues interfere with your daily routine?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do you depend on medication or substances to sleep?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often'],
    },
    {
      'question': 'Do you have vivid or disturbing dreams frequently?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you lie awake worrying at night?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you feel sleepy throughout the day?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
  ],
  'Panic Disorder': [
    {
      'question':
          'Do you experience sudden feelings of intense fear or terror?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often'],
    },
    {
      'question':
          'Do you feel like you can’t breathe during episodes of panic?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do your panic episodes occur without warning?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
    {
      'question': 'Do you avoid places where panic has occurred before?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you feel like something terrible is about to happen?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do you experience chest pain or dizziness during panic?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
    {
      'question': 'Do panic attacks make you fear you are losing control?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do these episodes affect your work or social life?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
    {
      'question': 'Do you constantly worry about having another panic attack?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
  ],
  'Resilience': [
    {
      'question': 'How quickly do you bounce back from a failure?',
      'options': ['Immediately', 'In a day', 'Takes time', 'Struggle a lot'],
    },
    {
      'question': 'Can you stay calm under pressure?',
      'options': ['Always', 'Mostly', 'Sometimes', 'Rarely'],
    },
    {
      'question': 'Do you see challenges as opportunities?',
      'options': ['Always', 'Often', 'Sometimes', 'Never'],
    },
    {
      'question': 'Do setbacks make you stronger?',
      'options': ['Yes, always', 'Usually', 'Rarely', 'Not at all'],
    },
    {
      'question': 'Do you learn from mistakes and try again?',
      'options': ['Always', 'Sometimes', 'Rarely', 'Never'],
    },
    {
      'question': 'How often do you feel in control of your life?',
      'options': ['Always', 'Often', 'Sometimes', 'Never'],
    },
    {
      'question': 'Do you stay positive during difficult times?',
      'options': ['Always', 'Often', 'Sometimes', 'Never'],
    },
    {
      'question': 'Do you believe you can overcome hardships?',
      'options': ['Absolutely', 'Mostly', 'Not really', 'No'],
    },
    {
      'question': 'Do you support others even when you’re down?',
      'options': ['Always', 'Often', 'Sometimes', 'Never'],
    },
  ],
  'Heartbreak': [
    {
      'question': 'How often do you think about a past emotional loss?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you find it hard to trust others again?',
      'options': ['Not at all', 'Slightly', 'Often', 'Completely'],
    },
    {
      'question': 'Do you feel emotionally numb or detached?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
    {
      'question': 'Do you avoid places or memories related to the heartbreak?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do you blame yourself for what happened?',
      'options': ['Never', 'Occasionally', 'Frequently', 'Always'],
    },
    {
      'question': 'Do you cry unexpectedly when reminded of the past?',
      'options': ['Never', 'Rarely', 'Sometimes', 'Often'],
    },
    {
      'question': 'Do you feel isolated since the emotional event?',
      'options': ['Never', 'Rarely', 'Often', 'Always'],
    },
    {
      'question': 'Do you struggle to open up emotionally again?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
    {
      'question': 'Do reminders of the person cause emotional distress?',
      'options': ['Never', 'Sometimes', 'Often', 'Always'],
    },
  ],
};
 */

import '../models/question_model.dart';

final Map<String, List<QuestionModel>> moodQuestionBank = {
  'Anxiety': [
    QuestionModel(
      question: 'How often do you feel nervous or on edge in public settings?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you find it hard to relax during quiet moments?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do you avoid situations that make you anxious?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you worry excessively about everyday things?',
      options: ['Not at all', 'A little', 'Quite a bit', 'Extremely'],
    ),
    QuestionModel(
      question: 'Does your mind race with thoughts at night?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you feel anxious without any clear reason?',
      options: ['Never', 'Rarely', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do you experience physical symptoms like sweating or shaking?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'How often do you seek reassurance from others?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do anxious thoughts interfere with your focus or sleep?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
  ],
  'Depression': [
    QuestionModel(
      question: 'Have you lost interest in things you used to enjoy?',
      options: ['Not at all', 'A little', 'Moderately', 'Extremely'],
    ),
    QuestionModel(
      question: 'Do you feel low or sad most of the day?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you struggle with low energy or fatigue?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you have trouble concentrating or making decisions?',
      options: ['Not at all', 'Slightly', 'Quite a bit', 'Extremely'],
    ),
    QuestionModel(
      question: 'Do you feel worthless or like a burden?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Have your eating or sleeping habits changed drastically?',
      options: ['No change', 'Somewhat', 'A lot', 'Completely'],
    ),
    QuestionModel(
      question: 'Do you cry unexpectedly or without reason?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do you withdraw from social interaction?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you feel like life is not worth living?',
      options: ['Never', 'Rarely', 'Sometimes', 'Often'],
    ),
  ],
  'Anger': [
    QuestionModel(
      question: 'How often do you lose your temper over small issues?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you feel irritated more often than calm?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do people say you have a short fuse?',
      options: ['Never', 'Rarely', 'Sometimes', 'Often'],
    ),
    QuestionModel(
      question: 'Do you have physical reactions when angry (e.g., clenching)?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Have you ever broken things out of anger?',
      options: ['Never', 'Once or twice', 'Sometimes', 'Frequently'],
    ),
    QuestionModel(
      question: 'Do you find it hard to forgive others?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you raise your voice when upset?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you regret how you express your anger?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do angry outbursts affect your relationships?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
  ],
  'Sleep Disturbance': [
    QuestionModel(
      question: 'Do you struggle to fall asleep easily?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you wake up multiple times during the night?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question:
          'Do you wake up earlier than intended and can’t fall back asleep?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you feel unrested even after sleeping?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do sleep issues interfere with your daily routine?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do you depend on medication or substances to sleep?',
      options: ['Never', 'Rarely', 'Sometimes', 'Often'],
    ),
    QuestionModel(
      question: 'Do you have vivid or disturbing dreams frequently?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you lie awake worrying at night?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you feel sleepy throughout the day?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
  ],
  'Panic Disorder': [
    QuestionModel(
      question: 'Do you experience sudden feelings of intense fear or terror?',
      options: ['Never', 'Rarely', 'Sometimes', 'Often'],
    ),
    QuestionModel(
      question: 'Do you feel like you can’t breathe during episodes of panic?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do your panic episodes occur without warning?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you avoid places where panic has occurred before?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you feel like something terrible is about to happen?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do you experience chest pain or dizziness during panic?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do panic attacks make you fear you are losing control?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do these episodes affect your work or social life?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you constantly worry about having another panic attack?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
  ],
  'Resilience': [
    QuestionModel(
      question: 'How quickly do you bounce back from a failure?',
      options: ['Immediately', 'In a day', 'Takes time', 'Struggle a lot'],
    ),
    QuestionModel(
      question: 'Can you stay calm under pressure?',
      options: ['Always', 'Mostly', 'Sometimes', 'Rarely'],
    ),
    QuestionModel(
      question: 'Do you see challenges as opportunities?',
      options: ['Always', 'Often', 'Sometimes', 'Never'],
    ),
    QuestionModel(
      question: 'Do setbacks make you stronger?',
      options: ['Yes, always', 'Usually', 'Rarely', 'Not at all'],
    ),
    QuestionModel(
      question: 'Do you learn from mistakes and try again?',
      options: ['Always', 'Sometimes', 'Rarely', 'Never'],
    ),
    QuestionModel(
      question: 'How often do you feel in control of your life?',
      options: ['Always', 'Often', 'Sometimes', 'Never'],
    ),
    QuestionModel(
      question: 'Do you stay positive during difficult times?',
      options: ['Always', 'Often', 'Sometimes', 'Never'],
    ),
    QuestionModel(
      question: 'Do you believe you can overcome hardships?',
      options: ['Absolutely', 'Mostly', 'Not really', 'No'],
    ),
    QuestionModel(
      question: 'Do you support others even when you’re down?',
      options: ['Always', 'Often', 'Sometimes', 'Never'],
    ),
  ],
  'Heartbreak': [
    QuestionModel(
      question: 'How often do you think about a past emotional loss?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you find it hard to trust others again?',
      options: ['Not at all', 'Slightly', 'Often', 'Completely'],
    ),
    QuestionModel(
      question: 'Do you feel emotionally numb or detached?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you avoid places or memories related to the heartbreak?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you blame yourself for what happened?',
      options: ['Never', 'Occasionally', 'Frequently', 'Always'],
    ),
    QuestionModel(
      question: 'Do you cry unexpectedly when reminded of the past?',
      options: ['Never', 'Rarely', 'Sometimes', 'Often'],
    ),
    QuestionModel(
      question: 'Do you feel isolated since the emotional event?',
      options: ['Never', 'Rarely', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do you struggle to open up emotionally again?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
    QuestionModel(
      question: 'Do reminders of the person cause emotional distress?',
      options: ['Never', 'Sometimes', 'Often', 'Always'],
    ),
  ],
};
