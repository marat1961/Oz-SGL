// Standard Generic Library (SGL) for Pascal
// Copyright (c) 2020, 2026 Marat Shaimardanov
// SPDX-License-Identifier: Apache-2.0

program SglTests;

{$IFDEF CONSOLE_TESTRUNNER}
{$APPTYPE CONSOLE}
{$ENDIF}

uses
  FastMM4,
  DUnitTestRunner,
  Oz.SGL.Collections in '..\src\Oz.SGL.Collections.pas',
  Oz.SGL.HandleManager in '..\src\Oz.SGL.HandleManager.pas',
  Oz.SGL.Hash in '..\src\Oz.SGL.Hash.pas',
  Oz.SGL.Utils in '..\src\Oz.SGL.Utils.pas',
  Oz.SGL.Test in 'Oz.SGL.Test.pas';

{$R *.RES}

begin
  DUnitTestRunner.RunRegisteredTests;
end.

