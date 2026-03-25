#!/usr/local/venv/bin/python3

# Requires python-tss-sdk, for interaction with SecretServer
# Reference: https://github.com/DelineaXPM/python-tss-sdk

from delinea.secrets.server import AccessTokenAuthorizer
from delinea.secrets.server import SecretServerCloud
from delinea.secrets.server import ServerSecret

import sys
import getopt

def myfunc(argv):
  secretnum = ""
  token = ""
  arg_help = "{0} -s 'secretnum' -t 'token'".format(argv[0])

  try:
    opts, args = getopt.getopt(argv[1:], "hs:t:", ["help", "secretnum=", "token="])
  except:
    print(arg_help)
    sys.exit(2)

  for opt, arg in opts:
    if opt in ("-h", "--help"):
      print(arg_help)  # print the help message
      sys.exit(2)
    elif opt in ("-s", "--secretnum"):
      secretnum = arg
    elif opt in ("-t", "--token"):
      token = arg

  authorizer = AccessTokenAuthorizer(token)
  secret_server = SecretServerCloud("company-domain", authorizer)
  secret = secret_server.get_secret(secretnum)

  for index, item in enumerate(secret['items']):
    if index == 1:
      print(item['itemValue'], end="")
      print(',', end="")
    if index == 2:
      print(item['itemValue'])

if __name__ == "__main__":
    myfunc(sys.argv)
