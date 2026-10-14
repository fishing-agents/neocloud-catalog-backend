{{/* SPDX-FileCopyrightText: 2026 Reza Jelveh */}}
{{/* SPDX-License-Identifier: MIT */}}
{{- define "ncb.fullname" -}}
{{- default .Chart.Name .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ncb.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end -}}

{{- define "ncb.image" -}}
{{ .Values.image.repository }}:{{ .Values.image.tag | default .Chart.AppVersion }}
{{- end -}}

{{/* No ConfigMap: the migrate hook runs before chart resources exist. */}}
{{- define "ncb.env" -}}
- name: RAILS_ENV
  value: production
- name: RAILS_LOG_TO_STDOUT
  value: "true"
- name: RAILS_SERVE_STATIC_FILES
  value: "true"
- name: BASE_URL
  value: {{ required "baseURL is required" .Values.baseURL | quote }}
- name: HIDE_EXAMPLES
  value: "true"
- name: DEVELOPER_EMAILS
  value: {{ join "," .Values.moderators | quote }}
- name: INGEST_PAUSED
  value: {{ .Values.ingest.paused | quote }}
- name: INGEST_SAMPLE_RATE
  value: {{ .Values.ingest.sampleRate | quote }}
- name: INGEST_REPORT_INTERVAL_SECONDS
  value: {{ .Values.ingest.reportIntervalSeconds | quote }}
- name: INGEST_RETRY_AFTER_SECONDS
  value: {{ .Values.ingest.retryAfterSeconds | quote }}
{{- with .Values.extraEnv }}
{{ toYaml . }}
{{- end }}
{{- end -}}

{{- define "ncb.pod" -}}
automountServiceAccountToken: false
securityContext:
  runAsNonRoot: true
{{- with .Values.imagePullSecrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end -}}

{{- define "ncb.container" -}}
image: {{ include "ncb.image" . }}
imagePullPolicy: {{ .Values.image.pullPolicy }}
securityContext:
  allowPrivilegeEscalation: false
  capabilities:
    drop: [ALL]
envFrom:
  - secretRef:
      name: {{ .Values.existingSecret }}
env:
  {{- include "ncb.env" . | nindent 2 }}
{{- end -}}
