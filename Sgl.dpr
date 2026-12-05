program Sgl;

{$APPTYPE CONSOLE}

{$R *.res}

uses
  FastMM4,
  System.SysUtils,
  Oz.SGL.Collections in 'src\Oz.SGL.Collections.pas',
  Oz.SGL.HandleManager in 'src\Oz.SGL.HandleManager.pas',
  Oz.SGL.Hash in 'src\Oz.SGL.Hash.pas',
  Oz.SGL.Heap in 'src\Oz.SGL.Heap.pas',
  Oz.SGL.Utils in 'src\Oz.SGL.Utils.pas';

begin
  try
    { TODO -oUser -cConsole Main : Insert code here }
  except
    on E: Exception do
      Writeln(E.ClassName, ': ', E.Message);
  end;
end.
