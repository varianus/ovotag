unit testogg;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_ogg, tag_Vorbis;

type


  ToggTestSetup = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  ToggTest = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  end;


implementation

function ToggTestSetup.GetFileName: string;
begin
  Result := TEST_PATH+'sample-ogg.ogg';
end;

function ToggTestSetup.GetClass: TTagReaderClass;
begin
  Result := ToggReader;
end;

function ToggTest.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := 'CUSTOM_UNUSED_TAG';
  UnusedVal := 'KeepMeOgg123';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TVorbisFrame);
  Result := True;
end;

initialization
  RegisterTestDecorator(ToggTestSetup, ToggTest);
end.
