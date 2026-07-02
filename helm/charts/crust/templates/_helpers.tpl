{{- define "crust.name" -}}
{{- .Chart.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "crust.fullname" -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "crust.labels" -}}
app.kubernetes.io/name: {{ include "crust.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "crust.selectorLabels" -}}
app.kubernetes.io/name: {{ include "crust.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
