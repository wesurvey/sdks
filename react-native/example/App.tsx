import React, { useState } from 'react';
import {
  Keyboard,
  Platform,
  Pressable,
  ScrollView,
  StatusBar,
  StyleSheet,
  Switch,
  Text,
  TextInput,
  View,
} from 'react-native';
import { SafeAreaProvider, SafeAreaView } from 'react-native-safe-area-context';
import { WeSurvey, type WeSurveyEvent, type WeSurveySession } from '@wesurvey/react-native';

function formatEvent(event: WeSurveyEvent): string {
  const hasPayload = event.payload && Object.keys(event.payload).length > 0;
  return hasPayload ? `${event.type} ${JSON.stringify(event.payload)}` : event.type;
}

export default function App() {
  const [url, setUrl] = useState('');
  const [fullScreen, setFullScreen] = useState(false);
  const [logs, setLogs] = useState<string[]>([]);
  const [session, setSession] = useState<WeSurveySession | null>(null);

  const appendLog = (line: string) => {
    setLogs((prev) => [...prev, line]);
  };

  const handlePresent = async () => {
    Keyboard.dismiss();
    try {
      const next = await WeSurvey.present({
        url: url.trim(),
        presentationMode: fullScreen ? 'fullScreen' : 'halfSheet',
        onEvent: (event) => appendLog(formatEvent(event)),
      });
      setSession(next);
    } catch (error) {
      appendLog(String(error));
    }
  };

  const handleDismiss = () => {
    Keyboard.dismiss();
    session?.dismiss();
  };

  return (
    <SafeAreaProvider>
      <StatusBar barStyle="dark-content" />
      <SafeAreaView style={styles.safeArea}>
        <View style={styles.container}>
          <View style={styles.header}>
            <Text style={styles.title}>WeSurvey example</Text>
            <Text style={styles.subtitle}>React Native App SDK</Text>
          </View>

          <View style={styles.card}>
            <Text style={styles.label}>Survey URL</Text>
            <TextInput
              style={styles.input}
              placeholder="https://…/s2/{sid}/{hash}/"
              placeholderTextColor="#9CA3AF"
              value={url}
              onChangeText={setUrl}
              autoCapitalize="none"
              autoCorrect={false}
              keyboardType="url"
              returnKeyType="go"
              clearButtonMode="while-editing"
              onSubmitEditing={handlePresent}
            />

            <View style={styles.switchRow}>
              <View style={styles.switchTextWrap}>
                <Text style={styles.switchLabel}>fullScreen</Text>
                <Text style={styles.switchHint}>
                  {fullScreen ? 'Full screen modal' : 'Half sheet (80% portrait / 50% landscape)'}
                </Text>
              </View>
              <Switch
                value={fullScreen}
                onValueChange={setFullScreen}
                trackColor={{ false: '#D1D5DB', true: '#0052D9' }}
              />
            </View>

            <View style={styles.buttonRow}>
              <Pressable
                style={({ pressed }) => [
                  styles.button,
                  styles.primaryButton,
                  pressed && styles.primaryButtonPressed,
                ]}
                onPress={handlePresent}
              >
                <Text style={styles.primaryButtonText}>Present</Text>
              </Pressable>
              <Pressable
                style={({ pressed }) => [
                  styles.button,
                  styles.secondaryButton,
                  pressed && styles.secondaryButtonPressed,
                ]}
                onPress={handleDismiss}
              >
                <Text style={styles.secondaryButtonText}>Dismiss</Text>
              </Pressable>
            </View>
          </View>

          <View style={styles.logSection}>
            <View style={styles.logHeader}>
              <Text style={styles.label}>Events</Text>
              {logs.length > 0 && (
                <Pressable onPress={() => setLogs([])} hitSlop={8}>
                  <Text style={styles.clearText}>Clear</Text>
                </Pressable>
              )}
            </View>
            <View style={styles.logCard}>
              <ScrollView
                style={styles.logScroll}
                contentContainerStyle={styles.logContent}
                keyboardShouldPersistTaps="handled"
              >
                {logs.length === 0 ? (
                  <Text style={styles.emptyLog}>No events yet.</Text>
                ) : (
                  <Text style={styles.logText} selectable>
                    {logs.join('\n')}
                  </Text>
                )}
              </ScrollView>
            </View>
          </View>
        </View>
      </SafeAreaView>
    </SafeAreaProvider>
  );
}

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: '#F5F7FA',
  },
  container: {
    flex: 1,
    paddingHorizontal: 16,
    paddingTop: 12,
    paddingBottom: 16,
    gap: 16,
  },
  header: {
    gap: 2,
  },
  title: {
    fontSize: 24,
    fontWeight: '700',
    color: '#1D2129',
  },
  subtitle: {
    fontSize: 13,
    color: '#6B7280',
  },
  card: {
    backgroundColor: '#FFFFFF',
    borderRadius: 12,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: '#E5E7EB',
    padding: 16,
    gap: 14,
  },
  label: {
    fontSize: 13,
    fontWeight: '600',
    color: '#4B5563',
  },
  input: {
    minHeight: 44,
    borderWidth: 1,
    borderColor: '#D1D5DB',
    borderRadius: 10,
    backgroundColor: '#F9FAFB',
    paddingHorizontal: 12,
    paddingVertical: 10,
    fontSize: 15,
    color: '#111827',
  },
  switchRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: 12,
  },
  switchTextWrap: {
    flex: 1,
    gap: 2,
  },
  switchLabel: {
    fontSize: 15,
    fontWeight: '500',
    color: '#111827',
  },
  switchHint: {
    fontSize: 12,
    color: '#6B7280',
  },
  buttonRow: {
    flexDirection: 'row',
    gap: 10,
    paddingTop: 2,
  },
  button: {
    flex: 1,
    minHeight: 44,
    borderRadius: 10,
    alignItems: 'center',
    justifyContent: 'center',
  },
  primaryButton: {
    backgroundColor: '#0052D9',
  },
  primaryButtonPressed: {
    backgroundColor: '#003CAB',
  },
  primaryButtonText: {
    fontSize: 15,
    fontWeight: '600',
    color: '#FFFFFF',
  },
  secondaryButton: {
    backgroundColor: '#FFFFFF',
    borderWidth: 1,
    borderColor: '#D1D5DB',
  },
  secondaryButtonPressed: {
    backgroundColor: '#F3F4F6',
  },
  secondaryButtonText: {
    fontSize: 15,
    fontWeight: '600',
    color: '#1D2129',
  },
  logSection: {
    flex: 1,
    gap: 8,
  },
  logHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  clearText: {
    fontSize: 13,
    fontWeight: '500',
    color: '#0052D9',
  },
  logCard: {
    flex: 1,
    backgroundColor: '#FFFFFF',
    borderRadius: 12,
    borderWidth: StyleSheet.hairlineWidth,
    borderColor: '#E5E7EB',
    overflow: 'hidden',
  },
  logScroll: {
    flex: 1,
  },
  logContent: {
    padding: 12,
    flexGrow: 1,
  },
  emptyLog: {
    fontSize: 13,
    color: '#9CA3AF',
  },
  logText: {
    fontFamily: Platform.select({ ios: 'Menlo', android: 'monospace' }),
    fontSize: 12,
    lineHeight: 18,
    color: '#1F2937',
  },
});
