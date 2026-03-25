#!/bin/bash
# =============================================================================
#  Author: Stephane Rossan
#  Inspired by below script
#  Reference:
#
#   - https://gist.github.com/chusiang/895f6406fbf9285c58ad0a3ace13d025
#
# =============================================================================

# Help.
if [[ "$1" == "-h" || "$1" == "--help" ]]; then
  echo "Usage: $0  <title> <message>"
  exit 0
fi

# Assembling
WEBHOOK_URL="https://company.webhook.office.com/webhookb2/[redacted]/IncomingWebhook/[redacted]

# Title .
TITLE=$1
if [[ ${TITLE} == "" ]]
then
  echo "No title specified."
  exit 1
fi
shift

# Text.
TEXT=$*
if [[ ${TEXT} == "" ]]
then
  echo "No message specified."
  exit 1
fi

# Convert formating.
JSON="{\"title\": \"${TITLE}\", \"text\": \"${TEXT}\" }"

# Post to Microsoft Teams Channel.
curl -H "Content-Type: application/json" -d "${JSON}" "${WEBHOOK_URL}"

