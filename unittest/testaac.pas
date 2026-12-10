unit testAAc;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_Mp4;

type


  TAAcTestSetup = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  TAAcTest = class(TAudioFileTest)
  published
    procedure TestNotUpdateable;
  end;


implementation

function TAAcTestSetup.GetFileName: string;
begin
  Result := TEST_PATH+'sample-aac.aac';
end;

function TAAcTestSetup.GetClass: TTagReaderClass;
begin
  Result := TMp4Reader;
end;

procedure TAAcTest.TestNotUpdateable;
var
  DummyOut: string;
begin
  AssertFalse(Tags.isUpdateable);
  DummyOut := GetTempFileName('', 'ovotag_aac_ro_') + '.aac';
  try
    AssertFalse(Tags.SaveToFile(DummyOut));
  finally
    if FileExists(DummyOut) then
      DeleteFile(DummyOut);
  end;
end;

initialization
  RegisterTestDecorator(TAAcTestSetup, TAAcTest);
end.
