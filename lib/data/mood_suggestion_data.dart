// mood_suggestion_data.dart
//import 'package:flutter/material.dart';

final Map<String, List<Map<String, String>>> moodSuggestions = {
  'Anxiety': [
    {
      'range': '0-10',
      'suggestion':
          'You seem calm. Keep practicing daily breathing exercises from Balance.',
    },
    {
      'range': '11-20',
      'suggestion':
          'You may be slightly anxious. Try guided meditations and yoga from Balance.',
    },
    {
      'range': '21-30',
      'suggestion':
          'High anxiety signs. Use journaling and breathing daily, talk to AI chatbot.',
    },
  ],
  'Depression': [
    {
      'range': '0-10',
      'suggestion': 'You’re doing okay. Continue with your self-care routines.',
    },
    {
      'range': '11-20',
      'suggestion': 'Mild symptoms. Try music/podcast therapy and journaling.',
    },
    {
      'range': '21-30',
      'suggestion':
          'You need support. Use AI Chatbot and daily check-ins to monitor mood.',
    },
  ],
  'Anger': [
    {
      'range': '0-10',
      'suggestion':
          'You seem calm. Focus on stress relief activities like breathing and journaling.',
    },
    {
      'range': '11-20',
      'suggestion':
          'Moderate anger. Try deep breathing, journaling, or listening to music/podcasts.',
    },
    {
      'range': '21-30',
      'suggestion':
          'You may need help controlling anger. Use mindfulness, breathing exercises, and chat with AI.',
    },
  ],
  'Sleep Disturbance': [
    {
      'range': '0-10',
      'suggestion':
          'Your sleep is good. Keep maintaining a consistent sleep routine.',
    },
    {
      'range': '11-20',
      'suggestion':
          'Sleep issues are mild. Try relaxation techniques like meditation and journaling before bed.',
    },
    {
      'range': '21-30',
      'suggestion':
          'You may be facing significant sleep disturbances. Try mindfulness, meditation, and seek professional help if necessary.',
    },
  ],
  'Panic Disorder': [
    {
      'range': '0-10',
      'suggestion': 'No signs of panic. Continue with your balanced routine.',
    },
    {
      'range': '11-20',
      'suggestion':
          'Mild panic signs. Incorporate deep breathing and mindfulness exercises.',
    },
    {
      'range': '21-30',
      'suggestion':
          'You are experiencing high panic levels. Use breathing exercises, talk to AI, and track your symptoms.',
    },
  ],
  'Resilience': [
    {
      'range': '0-10',
      'suggestion':
          'You have strong resilience. Keep up with your current self-care practices.',
    },
    {
      'range': '11-20',
      'suggestion':
          'Moderate resilience. Engage in activities like journaling, music therapy, and positive self-talk.',
    },
    {
      'range': '21-30',
      'suggestion':
          'You need to build resilience. Focus on mindfulness, social connections, and self-compassion.',
    },
  ],
  'Heartbreak': [
    {
      'range': '0-10',
      'suggestion':
          'You seem to have processed your heartbreak. Keep focusing on your personal growth.',
    },
    {
      'range': '11-20',
      'suggestion':
          'You’re healing but may need some emotional support. Journaling, music, and mindfulness can help.',
    },
    {
      'range': '21-30',
      'suggestion':
          'Heartbreak is affecting you significantly. Consider speaking to a therapist, journaling, and self-care activities.',
    },
  ],
};
